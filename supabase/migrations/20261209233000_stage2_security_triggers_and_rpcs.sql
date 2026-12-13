-- =====================================================================
-- Stage 2 Migration: Database Security, Trigger Fixes & Server-Side RPCs
-- Applied to Supabase project: ebsnhvrdabbvtcmzenqo
-- =====================================================================

-- 1. Allow 'release_credit' in wallet_transactions.kind
ALTER TABLE public.wallet_transactions
  DROP CONSTRAINT IF EXISTS wallet_transactions_kind_check;

ALTER TABLE public.wallet_transactions
  ADD CONSTRAINT wallet_transactions_kind_check
  CHECK (kind = ANY (ARRAY['sale_credit'::text, 'release_credit'::text, 'withdrawal_debit'::text, 'adjustment'::text, 'refund'::text]));

-- 2. Fix notification trigger functions (pass 6 arguments in correct order)
CREATE OR REPLACE FUNCTION private.trg_notify_cert()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform public.create_notification(
    new.student_id,
    'certificate_issued',
    'تم إصدار شهادتك لإكمال الدورة',
    'يمكنك الآن استعراض الشهادة ومشاركة رمز التحقق الخاص بها.',
    'course',
    new.course_id
  );
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.trg_notify_enroll()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_instr uuid;
begin
  select instructor_id into v_instr from public.courses where id = new.course_id;
  if v_instr is not null then
    perform public.create_notification(
      v_instr,
      'new_enrollment',
      'طالب جديد سجّل في دورتك',
      null,
      'course',
      new.course_id
    );
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.trg_notify_payment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_instr uuid;
begin
  if new.status = 'paid' and old.status is distinct from 'paid' then
    perform public.create_notification(
      new.student_id,
      'payment_approved',
      'تم تأكيد دفعتك وفتح الوصول للدورة',
      null,
      'course',
      new.course_id
    );
    select instructor_id into v_instr from public.courses where id = new.course_id;
    if v_instr is not null then
      perform public.create_notification(
        v_instr,
        'sale_confirmed',
        'تم تأكيد دفعة جديدة لدورتك',
        null,
        'course',
        new.course_id
      );
    end if;
  elsif new.status = 'rejected' and old.status is distinct from 'rejected' then
    perform public.create_notification(
      new.student_id,
      'payment_rejected',
      'تم رفض طلب الدفع الخاص بك',
      null,
      'course',
      new.course_id
    );
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.trg_notify_payout()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if new.status = 'paid' and old.status is distinct from 'paid' then
    perform public.create_notification(
      new.instructor_id,
      'payout_paid',
      'تم تحويل طلب السحب الخاص بك',
      new.admin_note,
      'payout_request',
      new.id
    );
  elsif new.status = 'rejected' and old.status is distinct from 'rejected' then
    perform public.create_notification(
      new.instructor_id,
      'payout_rejected',
      'تم رفض طلب السحب الخاص بك',
      new.admin_note,
      'payout_request',
      new.id
    );
  end if;
  return new;
end;
$function$;

-- 3. Secure notification functions so anon/authenticated cannot spam notifications directly
REVOKE EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text, text, uuid) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.notify_admins(text, text, text, text, uuid) FROM PUBLIC, anon, authenticated;

-- 4. Atomic admin review for instructor applications
CREATE OR REPLACE FUNCTION public.admin_review_instructor_application(
  p_application_id uuid,
  p_status text,
  p_note text DEFAULT ''
)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_app public.instructor_applications%rowtype;
  v_title text;
begin
  if not private.is_admin() then
    raise exception 'غير مصرح بهذا الإجراء';
  end if;

  if p_status not in ('approved', 'rejected', 'needs_more_info', 'pending') then
    raise exception 'حالة الطلب غير صالحة';
  end if;

  select * into v_app
  from public.instructor_applications
  where id = p_application_id
  for update;

  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  update public.instructor_applications
  set status = p_status,
      admin_note = nullif(btrim(coalesce(p_note, '')), ''),
      reviewed_by = (select auth.uid()),
      reviewed_at = now()
  where id = p_application_id;

  if p_status = 'approved' then
    update public.profiles
    set role = 'instructor',
        updated_at = now()
    where id = v_app.user_id
      and role <> 'admin';

    insert into public.instructor_wallets(instructor_id, currency)
    values (v_app.user_id, 'USD')
    on conflict (instructor_id) do nothing;

    v_title := 'تمت الموافقة على طلب انضمامك كمدرّس';
  elsif p_status = 'rejected' then
    update public.profiles
    set role = 'student',
        updated_at = now()
    where id = v_app.user_id
      and role <> 'admin';
    v_title := 'تمت مراجعة طلب انضمامك كمدرّس (مرفوض)';
  elsif p_status = 'needs_more_info' then
    v_title := 'طلب الانضمام كمدرّس يحتاج استكمال بيانات';
  else
    v_title := 'تم تحديث حالة طلب الانضمام كمدرّس';
  end if;

  perform public.create_notification(
    v_app.user_id,
    'instructor_application_reviewed',
    v_title,
    nullif(btrim(coalesce(p_note, '')), ''),
    'instructor_application',
    p_application_id
  );
end;
$function$;

REVOKE EXECUTE ON FUNCTION public.admin_review_instructor_application(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_review_instructor_application(uuid, text, text) TO authenticated;

-- 5. Protect assignment_submissions grading columns from student tampering & tighten assignments read
CREATE OR REPLACE FUNCTION private.guard_assignment_submission()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_is_manager boolean;
begin
  select (
    private.is_admin() or exists (
      select 1
      from public.assignments a
      join public.courses c on c.id = a.course_id
      where a.id = coalesce(new.assignment_id, old.assignment_id)
        and c.instructor_id = (select auth.uid())
    )
  ) into v_is_manager;

  if auth.uid() is not null and not coalesce(v_is_manager, false) then
    if tg_op = 'INSERT' then
      new.grade := null;
      new.feedback := null;
      new.graded_at := null;
    elsif tg_op = 'UPDATE' then
      if new.grade is distinct from old.grade
         or new.feedback is distinct from old.feedback
         or new.graded_at is distinct from old.graded_at then
        raise exception 'لا يمكن للطالب تعديل الدرجة أو ملاحظات التقييم';
      end if;
      new.submitted_at := now();
    end if;
  end if;
  return new;
end;
$function$;

DROP TRIGGER IF EXISTS guard_assignment_submission_trg ON public.assignment_submissions;
CREATE TRIGGER guard_assignment_submission_trg
  BEFORE INSERT OR UPDATE ON public.assignment_submissions
  FOR EACH ROW EXECUTE FUNCTION private.guard_assignment_submission();

DROP POLICY IF EXISTS assignments_course_access ON public.assignments;
CREATE POLICY assignments_course_access ON public.assignments
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.courses c
      WHERE c.id = assignments.course_id
        AND (c.instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
    )
    OR EXISTS (
      SELECT 1 FROM public.enrollments e
      WHERE e.course_id = assignments.course_id
        AND e.student_id = (SELECT auth.uid())
        AND e.status = ANY (ARRAY['active'::text, 'completed'::text])
    )
  );

-- 6. Quiz question management & server-side grading RPCs
CREATE OR REPLACE FUNCTION public.upsert_quiz_question_with_key(
  p_quiz_id uuid,
  p_question text,
  p_question_type text,
  p_options jsonb,
  p_correct_answers jsonb,
  p_points numeric DEFAULT 1,
  p_sort_order integer DEFAULT 0,
  p_question_id uuid DEFAULT NULL
)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_allowed boolean;
  v_qid uuid;
begin
  select (
    private.is_admin() or exists (
      select 1 from public.quizzes q
      join public.courses c on c.id = q.course_id
      where q.id = p_quiz_id and c.instructor_id = (select auth.uid())
    )
  ) into v_allowed;

  if not coalesce(v_allowed, false) then
    raise exception 'غير مصرح بإدارة أسئلة هذا الاختبار';
  end if;

  if p_question_id is null then
    insert into public.quiz_questions(quiz_id, question, question_type, options, points, sort_order)
    values (p_quiz_id, p_question, p_question_type, p_options, p_points, p_sort_order)
    returning id into v_qid;
  else
    update public.quiz_questions
    set question = p_question,
        question_type = p_question_type,
        options = p_options,
        points = p_points,
        sort_order = p_sort_order
    where id = p_question_id and quiz_id = p_quiz_id
    returning id into v_qid;

    if v_qid is null then
      raise exception 'السؤال غير موجود';
    end if;
  end if;

  insert into private.quiz_answer_keys(question_id, correct_answers)
  values (v_qid, p_correct_answers)
  on conflict (question_id) do update
    set correct_answers = excluded.correct_answers;

  return v_qid;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_quiz_answer_keys(p_quiz_id uuid)
 RETURNS TABLE(question_id uuid, correct_answers jsonb)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not (
    private.is_admin() or exists (
      select 1 from public.quizzes q
      join public.courses c on c.id = q.course_id
      where q.id = p_quiz_id and c.instructor_id = (select auth.uid())
    )
  ) then
    raise exception 'غير مصرح بعرض مفاتيح الإجابة';
  end if;

  return query
  select k.question_id, k.correct_answers
  from private.quiz_answer_keys k
  join public.quiz_questions qq on qq.id = k.question_id
  where qq.quiz_id = p_quiz_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(
  p_quiz_id uuid,
  p_answers jsonb
)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  v_quiz public.quizzes%rowtype;
  v_total_points numeric := 0;
  v_earned_points numeric := 0;
  v_score numeric := 0;
  v_passed boolean := false;
  v_attempt_id uuid;
  r record;
  v_student_ans jsonb;
begin
  if v_uid is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;

  select * into v_quiz from public.quizzes where id = p_quiz_id and is_published = true;
  if not found then
    raise exception 'الاختبار غير متاح';
  end if;

  if not (
    private.is_admin() or exists (
      select 1 from public.enrollments e
      where e.course_id = v_quiz.course_id
        and e.student_id = v_uid
        and e.status in ('active', 'completed')
    ) or exists (
      select 1 from public.courses c
      where c.id = v_quiz.course_id and c.instructor_id = v_uid
    )
  ) then
    raise exception 'يجب الاشتراك في الدورة قبل أداء الاختبار';
  end if;

  for r in
    select qq.id, qq.points, k.correct_answers
    from public.quiz_questions qq
    left join private.quiz_answer_keys k on k.question_id = qq.id
    where qq.quiz_id = p_quiz_id
  loop
    v_total_points := v_total_points + coalesce(r.points, 1);
    v_student_ans := coalesce(p_answers, '{}'::jsonb) -> (r.id::text);

    if r.correct_answers is not null and v_student_ans is not null then
      if v_student_ans = r.correct_answers then
        v_earned_points := v_earned_points + coalesce(r.points, 1);
      end if;
    end if;
  end loop;

  if v_total_points > 0 then
    v_score := round((v_earned_points / v_total_points) * 100, 2);
  else
    v_score := 100;
  end if;

  v_passed := v_score >= v_quiz.pass_percentage;

  insert into public.quiz_attempts(quiz_id, student_id, answers, score, passed)
  values (p_quiz_id, v_uid, coalesce(p_answers, '{}'::jsonb), v_score, v_passed)
  returning id into v_attempt_id;

  return jsonb_build_object(
    'attempt_id', v_attempt_id,
    'score', v_score,
    'passed', v_passed,
    'pass_percentage', v_quiz.pass_percentage,
    'earned_points', v_earned_points,
    'total_points', v_total_points
  );
end;
$function$;

-- 7. Certificate issuance & public verification RPCs
CREATE OR REPLACE FUNCTION public.claim_course_certificate(p_course_id uuid)
 RETURNS public.certificates
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  v_existing public.certificates%rowtype;
  v_enrolled boolean;
  v_total_lessons int;
  v_done_lessons int;
  v_unpassed_quizzes int;
  v_cert_num text;
  v_verif_code text;
begin
  if v_uid is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;

  select * into v_existing
  from public.certificates
  where student_id = v_uid and course_id = p_course_id;

  if found then
    return v_existing;
  end if;

  select exists (
    select 1 from public.enrollments
    where student_id = v_uid and course_id = p_course_id and status in ('active', 'completed')
  ) into v_enrolled;

  if not v_enrolled then
    raise exception 'أنت غير مسجل في هذه الدورة';
  end if;

  select count(*) into v_total_lessons
  from public.lessons l
  join public.course_sections s on s.id = l.section_id
  where s.course_id = p_course_id;

  if v_total_lessons = 0 then
    raise exception 'لا تحتوي الدورة على دروس مكتملة لإصدار شهادة';
  end if;

  select count(*) into v_done_lessons
  from public.lesson_progress lp
  join public.lessons l on l.id = lp.lesson_id
  join public.course_sections s on s.id = l.section_id
  where s.course_id = p_course_id
    and lp.student_id = v_uid
    and lp.completed = true;

  if v_done_lessons < v_total_lessons then
    raise exception 'يجب إكمال جميع دروس الدورة أولاً (% من %)', v_done_lessons, v_total_lessons;
  end if;

  select count(*) into v_unpassed_quizzes
  from public.quizzes q
  where q.course_id = p_course_id
    and q.is_published = true
    and not exists (
      select 1 from public.quiz_attempts qa
      where qa.quiz_id = q.id and qa.student_id = v_uid and qa.passed = true
    );

  if v_unpassed_quizzes > 0 then
    raise exception 'يجب اجتياز جميع اختبارات الدورة المنشورة قبل إصدار الشهادة';
  end if;

  update public.enrollments
  set status = 'completed',
      completed_at = coalesce(completed_at, now())
  where student_id = v_uid and course_id = p_course_id;

  v_cert_num := 'LMH-' || to_char(now(), 'YYYY') || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
  v_verif_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));

  insert into public.certificates(student_id, course_id, certificate_number, verification_code)
  values (v_uid, p_course_id, v_cert_num, v_verif_code)
  returning * into v_existing;

  return v_existing;
end;
$function$;

CREATE OR REPLACE FUNCTION public.verify_certificate_code(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_cert public.certificates%rowtype;
  v_student_name text;
  v_course_title text;
begin
  select * into v_cert
  from public.certificates
  where upper(verification_code) = upper(btrim(coalesce(p_code, '')))
     or upper(certificate_number) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if not found then
    return jsonb_build_object('valid', false);
  end if;

  select full_name into v_student_name from public.profiles where id = v_cert.student_id;
  select title into v_course_title from public.courses where id = v_cert.course_id;

  if (select auth.uid()) is not null then
    insert into public.certificate_verifications(certificate_id, checked_by)
    values (v_cert.id, (select auth.uid()));
  end if;

  return jsonb_build_object(
    'valid', true,
    'certificate_number', v_cert.certificate_number,
    'verification_code', v_cert.verification_code,
    'issued_at', v_cert.issued_at,
    'student_name', coalesce(v_student_name, 'طالب في أكاديمية لمحة'),
    'course_title', coalesce(v_course_title, 'دورة تدريبية')
  );
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_public_profiles(p_ids uuid[])
 RETURNS TABLE(id uuid, full_name text, avatar_path text, role text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p.id, p.full_name, p.avatar_path, p.role
  from public.profiles p
  where p.id = any(p_ids)
    and p.account_status = 'active';
$function$;

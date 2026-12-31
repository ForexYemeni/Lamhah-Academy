-- Fix verify_certificate_code: type mismatch crash (42883 text = uuid).
--
-- The attempts-lookup branch joined interactive_courses with
--   `on c.id::text = a.course_id`
-- but interactive_exam_attempts.course_id is uuid, so any lookup that did
-- not find the code in `certificates` failed to plan the second query and
-- the whole RPC errored (the app showed "تعذر التحقق من الشهادة").
--
-- Fix: uuid = uuid join (`a.course_id = c.id`). Definition otherwise
-- identical to the live prod function; applied to prod on 2026-12-31 and
-- verified: {"valid": false} for unknown codes, full payload for
-- LMH-5004373 (score 90, ECG course).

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
  v_att record;
begin
  select * into v_cert
  from public.certificates
  where upper(verification_code) = upper(btrim(coalesce(p_code, '')))
     or upper(certificate_number) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if found then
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
  end if;

  select a.certificate_code, a.score_pct, a.created_at, a.user_id,
         coalesce(c.title, a.course_title) as title
  into v_att
  from public.interactive_exam_attempts a
  left join public.interactive_courses c on a.course_id = c.id
  where a.passed = true
    and upper(a.certificate_code) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if found then
    select full_name into v_student_name from public.profiles where id = v_att.user_id;
    v_course_title := coalesce(v_att.title, '');
    v_course_title := regexp_replace(v_course_title, 'دورة تفاعلية', '', 'g');
    v_course_title := regexp_replace(v_course_title, 'التفاعلية', '', 'g');
    v_course_title := regexp_replace(v_course_title, 'التفاعلي', '', 'g');
    v_course_title := btrim(regexp_replace(v_course_title, '\s+', ' ', 'g'));
    if v_course_title = '' then
      v_course_title := 'دورة طبية متقدمة';
    end if;
    return jsonb_build_object(
      'valid', true,
      'certificate_number', v_att.certificate_code,
      'verification_code', v_att.certificate_code,
      'issued_at', v_att.created_at,
      'student_name', coalesce(v_student_name, 'متدرب أكاديمية لمحة'),
      'course_title', v_course_title,
      'score_pct', v_att.score_pct,
      'signer_name', 'إدارة أكاديمية لمحة الطبية',
      'signer_title', 'المدير الأكاديمي — LAMHAH ACADEMY'
    );
  end if;

  return jsonb_build_object('valid', false);
end;
$function$;

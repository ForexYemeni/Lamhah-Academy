-- verify_certificate_code: recognize academic-semester and diploma certs.
--
-- Symptom: a student who completed a semester in the المناهج التعليمية
-- (Sanaa curricula) system held certificate LMH-5770789, but verification
-- returned "تعذر التحقق" — the function only looked in `certificates` and
-- `interactive_exam_attempts`, while the curricula system stores semester
-- certificates in its own `academic_semester_exam_attempts` table.
--
-- Fix (read-only towards those systems — no schema/data/function changes on
-- their side): two additional lookup branches in the verification RPC only.
-- Applied to prod on 2026-12-31 and verified:
--   LMH-5770789 -> valid:true (محمد، إتمام الترم الثاني — المستوى 2 تخصص
--                 التمريض، 84%, level 2 / semester 2)
--   LMH-5004373 -> valid:true (interactive path unchanged)
--   unknown     -> {"valid": false}
--
-- No app/Vercel change required: the verify page calls this RPC directly.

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
  v_sem record;
  v_dip record;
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

  -- Academic semester certificates (المناهج التعليمية): read-only lookup in
  -- the curricula system's own attempts table; student_name and
  -- certificate_title are stored at issuance time.
  select s.certificate_code, s.score_pct, s.created_at, s.student_name,
         s.certificate_title, s.level_number, s.semester_number
  into v_sem
  from public.academic_semester_exam_attempts s
  where s.passed = true
    and upper(s.certificate_code) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if found then
    return jsonb_build_object(
      'valid', true,
      'certificate_number', v_sem.certificate_code,
      'verification_code', v_sem.certificate_code,
      'issued_at', v_sem.created_at,
      'student_name', coalesce(v_sem.student_name, 'متدرب أكاديمية لمحة'),
      'course_title', coalesce(v_sem.certificate_title, 'إتمام ترم دراسي'),
      'score_pct', v_sem.score_pct,
      'level_number', v_sem.level_number,
      'semester_number', v_sem.semester_number,
      'signer_name', 'إدارة أكاديمية لمحة الطبية',
      'signer_title', 'المدير الأكاديمي — LAMHAH ACADEMY'
    );
  end if;

  -- Diploma (track) certificates: read-only lookup.
  select d.certificate_code, d.average_score, d.completed_courses_count,
         d.hours_count, d.issued_at, d.student_name, d.track_title
  into v_dip
  from public.diploma_certificates d
  where upper(d.certificate_code) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if found then
    return jsonb_build_object(
      'valid', true,
      'certificate_number', v_dip.certificate_code,
      'verification_code', v_dip.certificate_code,
      'issued_at', v_dip.issued_at,
      'student_name', coalesce(v_dip.student_name, 'متدرب أكاديمية لمحة'),
      'course_title', coalesce(v_dip.track_title, 'دبلوم تخصصي'),
      'score_pct', v_dip.average_score,
      'completed_courses_count', v_dip.completed_courses_count,
      'hours_count', v_dip.hours_count,
      'signer_name', 'إدارة أكاديمية لمحة الطبية',
      'signer_title', 'المدير الأكاديمي — LAMHAH ACADEMY'
    );
  end if;

  return jsonb_build_object('valid', false);
end;
$function$;

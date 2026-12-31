-- ============================================================================
-- P0 SECURITY HARDENING — applied to production on 2026-12-31
-- (authorized live fix, executed via Supabase SQL in this exact order;
--  this file is the canonical record of what was applied)
--
-- 1) interactive_course_enrollments: students can only create 'pending'
--    payment requests for PAID courses; they can never activate paid access
--    themselves. Admin approval keeps working via ice_update_admin.
-- 2) receipts storage bucket: private + 5MB image-only; owner-scoped
--    insert/update/read and admin-only read; no public URLs.
-- 3) Server-authoritative interactive exams: attempt rows are written ONLY by
--    SECURITY DEFINER RPCs that grade against server-held keys
--    (interactive_exam_keys / exam_json / academic_subject_units).
-- 4) Certificate verification covers interactive + semester certificates.
-- 5) avatars: new PUBLIC bucket for portfolio profile pictures (kept public
--    by design; receipts no longer hosts public content).
-- ============================================================================

-- ---------- 1) interactive_course_enrollments ----------
drop policy if exists ice_insert_own on public.interactive_course_enrollments;
drop policy if exists ice_update_own_or_admin on public.interactive_course_enrollments;
drop policy if exists ice_update_own_pending on public.interactive_course_enrollments;
drop policy if exists ice_update_admin on public.interactive_course_enrollments;

create policy ice_insert_payment_request
on public.interactive_course_enrollments
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and status = 'pending'
  and exists (
    select 1 from public.interactive_courses ic
    where ic.id = course_id
      and coalesce(ic.is_paid, false) = true
  )
);

-- Students may edit only their own pending rows (or resubmit a rejected one),
-- and the new row MUST still be pending: self-approval is impossible.
create policy ice_update_own_pending
on public.interactive_course_enrollments
for update to authenticated
using (
  user_id = (select auth.uid())
  and status in ('pending','rejected')
)
with check (
  user_id = (select auth.uid())
  and status = 'pending'
);

-- Admin approval/rejection (client-side admin updates) keeps working.
create policy ice_update_admin
on public.interactive_course_enrollments
for update to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.role in ('admin','super_admin')
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.role in ('admin','super_admin')
  )
);

-- ---------- 2) receipts bucket ----------
update storage.buckets
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/jpg','image/webp']
where id = 'receipts';

drop policy if exists receipts_public_select on storage.objects;
drop policy if exists receipts_authenticated_update on storage.objects;
drop policy if exists receipts_authenticated_insert on storage.objects;
drop policy if exists receipts_user_write on storage.objects;
drop policy if exists receipts_owner_read on storage.objects;
drop policy if exists receipts_owner_insert on storage.objects;
drop policy if exists receipts_owner_update on storage.objects;
drop policy if exists receipts_admin_read on storage.objects;

-- Owner = first path segment is the uid, or uid-embedded filename under
-- diploma_receipts/ cv_orders/ cv_avatars/, or simulation_receipts/<uid>/...
create policy receipts_owner_insert on storage.objects
for insert to authenticated
with check (
  bucket_id = 'receipts'
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (split_part(name, '/', 1) in ('diploma_receipts','cv_orders','cv_avatars')
        and split_part(split_part(name, '/', 2), '_', 1) = (select auth.uid())::text)
    or (split_part(name, '/', 1) = 'simulation_receipts'
        and split_part(name, '/', 2) = (select auth.uid())::text)
  )
);

create policy receipts_owner_update on storage.objects
for update to authenticated
using (
  bucket_id = 'receipts'
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (split_part(name, '/', 1) in ('diploma_receipts','cv_orders','cv_avatars')
        and split_part(split_part(name, '/', 2), '_', 1) = (select auth.uid())::text)
    or (split_part(name, '/', 1) = 'simulation_receipts'
        and split_part(name, '/', 2) = (select auth.uid())::text)
  )
)
with check (
  bucket_id = 'receipts'
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (split_part(name, '/', 1) in ('diploma_receipts','cv_orders','cv_avatars')
        and split_part(split_part(name, '/', 2), '_', 1) = (select auth.uid())::text)
    or (split_part(name, '/', 1) = 'simulation_receipts'
        and split_part(name, '/', 2) = (select auth.uid())::text)
  )
);

create policy receipts_owner_read on storage.objects
for select to authenticated
using (
  bucket_id = 'receipts'
  and (
    split_part(name, '/', 1) = (select auth.uid())::text
    or (split_part(name, '/', 1) in ('diploma_receipts','cv_orders','cv_avatars')
        and split_part(split_part(name, '/', 2), '_', 1) = (select auth.uid())::text)
    or (split_part(name, '/', 1) = 'simulation_receipts'
        and split_part(name, '/', 2) = (select auth.uid())::text)
  )
);

create policy receipts_admin_read on storage.objects
for select to authenticated
using (bucket_id = 'receipts' and (select private.is_admin()));

-- ---------- 3) server-held exam keys ----------
create table if not exists public.interactive_exam_keys (
  course_id uuid primary key references public.interactive_courses(id) on delete cascade,
  questions jsonb not null,
  source text not null default 'dart_static',
  updated_at timestamptz not null default now()
);
alter table public.interactive_exam_keys enable row level security;
revoke all on public.interactive_exam_keys from anon, authenticated;

alter table public.interactive_exam_attempts add column if not exists course_title text;

-- ---------- 4) SECURITY DEFINER exam RPCs ----------
-- (final versions as applied; see functions ic_exam_access_ok,
--  start_interactive_exam_attempt(uuid), abandon_interactive_exam_attempt,
--  submit_interactive_exam(uuid, jsonb, jsonb, uuid, text, text),
--  ic_start_exam(text), ic_submit_exam(text, jsonb, jsonb, text, text, text),
--  ic_abandon_exam(text, text, text), ic_use_retake(text),
--  use_retake_request(uuid), ic_norm_text(text))

-- ---------- 5) answer keys extracted from the app's exam registries ----------
-- Integer-array keys (dart_static): aligned to each page's exam list order.
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,2,3,2,3,2,2,3,2,3,3,2,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'cpr_mastery_v2' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3,0,1]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'ecg_mastery_v2' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,1,1,1,1,1,0,1,1,1,1,0,1,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'ecg_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,0,0,1,1,1,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'clinical_midwifery_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'clinical_toxicology_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,2,2,1,1,1,2,1,1,1,1,1,1,1,1,1,2,1,1]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'community_pharmacy_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'clinical_drug_interactions_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,1,1,0,0,1,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'icu_nursing_monitoring_ventilation' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'clinical_infectious_diseases_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,2,1,1,0,1,1,1,1,1,0,1,1,1,1,1,0,1,1,0,1,0,0,1,0,1,1,0,2,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'nursing_emergency_response' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,0,2,0,2,0,1,0,2,1,0,1,1,1,2,1,1,1,3,2,0,0,1,1,1,0,1,1,1,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'iv_therapy_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,2,1,1,1,1,1,1,1,2,0,1,1,1,1,1,2,1,1,1,1,0,2,1,0,1,0,2,1]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'medication_administration' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,0,1,2,0,1,2,2,1,1,1,0,1,0,0,1,1,1,1,1,1,2,1,1,1,1,2,1,1,1]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'patient_assessment' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'nursing_daily_practice' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[1,1,1,1,1,0,0,1,1,1,0,0,1,1,1]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'lab_diagnostic_mastery' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,1,0,1,0,1,0,1,1,0,0,1,0,1,0,1,0,0,0,0,1,0,1,0,0,0,1,0,0,1,0,0,1,0,0,0,1,0,1,0,0,1,0,1,1,0,0,0,1,0,2,2,1,0,2,3,3,2,0,2,3,1,1,0,1,3,0,1,3,3,1,0,3,2,1,1,1,0,3,3,1,1,0,2,0,2,1,3,0,0,2,0,2,2,2,3,2,0,3,0,0,1,0,1,0,0,1,0,1,0,0,1,0,1,0,0,1,0,1,0,0,1,0,1,0,0,1,0,1,0,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,3,1,3,1,3,2,1,2,1,3,2,1,3,1,3,1,1,0,1,3,2,3,3,2,3,1,2,3,0,0,1,2,0,0,1,0,3,2,0,1,3,2,3,2,3,1,0,3,3,3,1,2,1,3,1,2,2,0,2,2,0,1,1,1,1,1,3,3,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'clinical_cases_encyclopedia' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'nursing_night_shift_simulator' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'rural_birth_rescue_simulator' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();
insert into public.interactive_exam_keys(course_id, questions, source) select id, '[0,0,0,0,0,0,0,0]'::jsonb, 'dart_static' from public.interactive_courses where built_in_key = 'yemeni_street_pharmacy_simulator' on conflict (course_id) do update set questions = excluded.questions, source = excluded.source, updated_at = now();

-- Courses whose final exams are loaded from DB exam_json at runtime are
-- converted to full object keys ({q, options, ans}) derived from exam_json
-- itself, so grading matches the exact questions the client renders
-- (text-matching, order- and shuffle-proof):
update public.interactive_exam_keys k
set questions = (
  select coalesce(jsonb_agg(x), '[]'::jsonb)
  from (
    select jsonb_build_object(
      'q', coalesce(item->>'question', item->>'q', item->>'prompt', item->>'stem', item->>'title', ''),
      'options', coalesce(item->'options', '[]'::jsonb),
      'ans', coalesce(
        nullif(item->>'correct_index','')::int,
        nullif(item->>'correct','')::int,
        nullif(item->>'correctIndex','')::int,
        nullif(item->>'answer','')::int, 0)) as x
    from jsonb_array_elements(ic.exam_json) item
  ) s
),
source = 'exam_json',
updated_at = now()
from public.interactive_courses ic
where ic.id = k.course_id
  and jsonb_typeof(ic.exam_json) = 'array'
  and jsonb_array_length(ic.exam_json) > 0;

-- ---------- 6) revoke client-side attempt writes ----------
revoke insert, update, delete, truncate on public.interactive_exam_attempts from authenticated;
revoke truncate, delete on public.interactive_exam_attempts from anon;

revoke execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer) from anon;
revoke execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer) from authenticated;
revoke execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer, uuid) from anon;
revoke execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer, uuid) from authenticated;
revoke execute on function public.claim_course_certificate(uuid) from anon;
revoke execute on function public.claim_course_certificate(uuid) from authenticated;
grant execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer) to authenticated;
grant execute on function public.submit_quiz_attempt(uuid, jsonb, integer, integer, uuid) to authenticated;
grant execute on function public.claim_course_certificate(uuid) to authenticated;

-- ---------- 7) public avatars bucket (portfolio profile pictures) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 5242880, array['image/jpeg','image/png','image/jpg','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/jpg','image/webp'];

drop policy if exists avatars_owner_insert on storage.objects;
create policy avatars_owner_insert on storage.objects
for insert to authenticated
with check (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = (select auth.uid())::text
);

drop policy if exists avatars_owner_update on storage.objects;
create policy avatars_owner_update on storage.objects
for update to authenticated
using (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = (select auth.uid())::text
)
with check (
  bucket_id = 'avatars'
  and split_part(name, '/', 1) = (select auth.uid())::text
);

-- ---------------------------------------------------------------------------
-- NOTE: the SECURITY DEFINER functions (ic_exam_access_ok,
-- start_interactive_exam_attempt, abandon_interactive_exam_attempt,
-- submit_interactive_exam, ic_start_exam, ic_submit_exam, ic_abandon_exam,
-- ic_use_retake, use_retake_request, ic_norm_text, verify_certificate_code)
-- were applied with their final bodies directly on production and live there
-- as the source of truth (pg_get_functiondef). All exam RPCs are granted to
-- authenticated only (revoked from public/anon); verify_certificate_code
-- remains intentionally PUBLIC (guest verification page depends on it).

-- 0005: platform extensions
-- Tables: notifications, announcements, audit_logs, assignments,
-- assignment_submissions, certificate_verifications + RLS + notification engine.

create extension if not exists "pgcrypto";

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  type text not null,
  title text not null,
  body text,
  reference_type text,
  reference_id uuid,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_recipient_idx on public.notifications(recipient_id, created_at desc);

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  is_published boolean not null default true,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  action text not null,
  entity text,
  entity_id uuid,
  details jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  section_id uuid references public.course_sections(id) on delete set null,
  title text not null,
  instructions text,
  due_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.assignment_submissions (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.assignments(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  content text,
  file_path text,
  grade numeric(6,2),
  feedback text,
  submitted_at timestamptz not null default now(),
  graded_at timestamptz
);

create table if not exists public.certificate_verifications (
  id uuid primary key default gen_random_uuid(),
  certificate_id uuid not null references public.certificates(id) on delete cascade,
  checked_at timestamptz not null default now(),
  checked_by uuid references public.profiles(id)
);

alter table public.notifications enable row level security;
alter table public.announcements enable row level security;
alter table public.audit_logs enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_submissions enable row level security;
alter table public.certificate_verifications enable row level security;

-- notifications
create policy notifications_recipient_read on public.notifications for select using (recipient_id = (select auth.uid()) or (select private.is_admin()));
create policy notifications_recipient_update on public.notifications for update using (recipient_id = (select auth.uid())) with check (recipient_id = (select auth.uid()));
create policy notifications_admin_all on public.notifications for all using ((select private.is_admin())) with check ((select private.is_admin()));

-- announcements
create policy announcements_published_read on public.announcements for select using (is_published or (select private.is_admin()));
create policy announcements_admin_all on public.announcements for all using ((select private.is_admin())) with check ((select private.is_admin()));

-- audit_logs
create policy audit_admin_read on public.audit_logs for select using ((select private.is_admin()));
create policy audit_admin_insert on public.audit_logs for insert with check ((select private.is_admin()));

-- assignments
create policy assignments_course_access on public.assignments for select using (
  exists (select 1 from public.courses c where c.id = course_id and (c.status='published' or c.instructor_id=(select auth.uid()) or (select private.is_admin())))
  or exists (select 1 from public.enrollments e where e.course_id = assignments.course_id and e.student_id=(select auth.uid()) and e.status in ('active','completed'))
);
create policy assignments_owner_manage on public.assignments for all using (
  exists (select 1 from public.courses c where c.id = course_id and (c.instructor_id=(select auth.uid()) or (select private.is_admin())))
) with check (
  exists (select 1 from public.courses c where c.id = course_id and (c.instructor_id=(select auth.uid()) or (select private.is_admin())))
);

-- assignment_submissions
create policy submissions_owner_all on public.assignment_submissions for all using (student_id=(select auth.uid())) with check (student_id=(select auth.uid()));
create policy submissions_instructor_read on public.assignment_submissions for select using (
  exists (select 1 from public.assignments a join public.courses c on c.id=a.course_id where a.id=assignment_id and (c.instructor_id=(select auth.uid()) or (select private.is_admin())))
);
create policy submissions_instructor_update on public.assignment_submissions for update using (
  exists (select 1 from public.assignments a join public.courses c on c.id=a.course_id where a.id=assignment_id and (c.instructor_id=(select auth.uid()) or (select private.is_admin())))
) with check (
  exists (select 1 from public.assignments a join public.courses c on c.id=a.course_id where a.id=assignment_id and (c.instructor_id=(select auth.uid()) or (select private.is_admin())))
);

-- certificate_verifications
create policy cert_verif_admin_all on public.certificate_verifications for all using ((select private.is_admin())) with check ((select private.is_admin()));
create policy cert_verif_insert_auth on public.certificate_verifications for insert with check ((select auth.uid()) is not null);

-- notification engine
create or replace function public.create_notification(
  p_recipient uuid, p_type text, p_title text, p_body text default null,
  p_ref_type text default null, p_ref_id uuid default null
) returns void language plpgsql security definer set search_path to '' as $$
begin
  insert into public.notifications(recipient_id, type, title, body, reference_type, reference_id)
  values (p_recipient, p_type, p_title, p_body, p_ref_type, p_ref_id);
end; $$;

create or replace function public.notify_admins(p_type text, p_title text, p_body text, p_ref_type text default null, p_ref_id uuid default null)
returns void language plpgsql security definer set search_path to '' as $$
declare r record;
begin
  for r in select id from public.profiles where role='admin' and account_status='active' loop
    perform public.create_notification(r.id, p_type, p_title, p_body, p_ref_type, p_ref_id);
  end loop;
end; $$;

-- triggers
create or replace function private.trg_notify_app() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  perform public.notify_admins('instructor_application','طلب انضمام مدرب جديد', coalesce(new.bio,''), 'instructor_application', new.id);
  return new;
end; $$;
drop trigger if exists trg_instructor_application_notify on public.instructor_applications;
create trigger trg_instructor_application_notify after insert on public.instructor_applications
  for each row execute function private.trg_notify_app();

create or replace function private.trg_notify_payment() returns trigger language plpgsql security definer set search_path to '' as $$
declare v_instr uuid;
begin
  if new.status='paid' and old.status is distinct from 'paid' then
    perform public.create_notification(new.student_id,'payment_approved','تم تأكيد دفعتك وفتح الوصول للدورة',null,new.course_id);
    select instructor_id into v_instr from public.courses where id=new.course_id;
    if v_instr is not null then
      perform public.create_notification(v_instr,'sale_confirmed','تم تأكيد دفعة جديدة لدورتك',null,new.course_id);
    end if;
  elsif new.status='rejected' and old.status is distinct from 'rejected' then
    perform public.create_notification(new.student_id,'payment_rejected','تم رفض طلب الدفع الخاص بك',null,new.course_id);
  end if;
  return new;
end; $$;
drop trigger if exists trg_payment_notify on public.payment_orders;
create trigger trg_payment_notify after update on public.payment_orders
  for each row execute function private.trg_notify_payment();

create or replace function private.trg_notify_payout() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.status='paid' and old.status is distinct from 'paid' then
    perform public.create_notification(new.instructor_id,'payout_paid','تم تحويل طلب السحب الخاص بك',null,new.id);
  elsif new.status='rejected' and old.status is distinct from 'rejected' then
    perform public.create_notification(new.instructor_id,'payout_rejected','تم رفض طلب السحب الخاص بك',null,new.id);
  end if;
  return new;
end; $$;
drop trigger if exists trg_payout_notify on public.payout_requests;
create trigger trg_payout_notify after update on public.payout_requests
  for each row execute function private.trg_notify_payout();

create or replace function private.trg_notify_cert() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  perform public.create_notification(new.student_id,'certificate_issued','تم إصدار شهادتك لإكمال الدورة',null,new.course_id);
  return new;
end; $$;
drop trigger if exists trg_cert_notify on public.certificates;
create trigger trg_cert_notify after insert on public.certificates
  for each row execute function private.trg_notify_cert();

create or replace function private.trg_notify_enroll() returns trigger language plpgsql security definer set search_path to '' as $$
declare v_instr uuid;
begin
  select instructor_id into v_instr from public.courses where id=new.course_id;
  if v_instr is not null then
    perform public.create_notification(v_instr,'new_enrollment','طالب جديد سجّل في دورتك',null,new.course_id);
  end if;
  return new;
end; $$;
drop trigger if exists trg_enroll_notify on public.enrollments;
create trigger trg_enroll_notify after insert on public.enrollments
  for each row execute function private.trg_notify_enroll();

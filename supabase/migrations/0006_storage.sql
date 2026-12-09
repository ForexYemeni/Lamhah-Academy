-- 0006: storage buckets + object policies

insert into storage.buckets (id, name, public) values
  ('avatars','avatars',true),
  ('course-covers','course-covers',true),
  ('lesson-content','lesson-content',false),
  ('receipts','receipts',false)
on conflict (id) do nothing;

-- avatars: public read; owner writes own folder
create policy avatars_public_read on storage.objects for select using (bucket_id='avatars');
create policy avatars_user_write on storage.objects for insert with check (bucket_id='avatars' and (select auth.uid())::text = split_part(name,'/',1));
create policy avatars_user_delete on storage.objects for delete using (bucket_id='avatars' and (select auth.uid())::text = split_part(name,'/',1));

-- course-covers: public read; instructor/admin write
create policy covers_public_read on storage.objects for select using (bucket_id='course-covers');
create policy covers_manager_write on storage.objects for insert with check (bucket_id='course-covers' and ((select private.is_active_instructor()) or (select private.is_admin())));
create policy covers_manager_delete on storage.objects for delete using (bucket_id='course-covers' and ((select private.is_active_instructor()) or (select private.is_admin())));

-- lesson-content: restricted read (enrolled student / course owner / admin); instructor writes own course folder
create policy lesson_content_read on storage.objects for select using (
  bucket_id='lesson-content' and (
    (select private.is_admin()) or
    exists (select 1 from public.enrollments e where e.student_id=(select auth.uid()) and e.status in ('active','completed') and e.course_id::text = split_part(name,'/',1)) or
    exists (select 1 from public.courses c where c.instructor_id=(select auth.uid()) and c.id::text = split_part(name,'/',1))
  )
);
create policy lesson_content_write on storage.objects for insert with check (
  bucket_id='lesson-content' and ((select private.is_active_instructor()) or (select private.is_admin()))
  and exists (select 1 from public.courses c where c.instructor_id=(select auth.uid()) and c.id::text = split_part(name,'/',1))
);

-- receipts: owner uploads own folder; owner + admin read
create policy receipts_owner_read on storage.objects for select using (bucket_id='receipts' and (select auth.uid())::text = split_part(name,'/',1));
create policy receipts_admin_read on storage.objects for select using (bucket_id='receipts' and (select private.is_admin()));
create policy receipts_user_write on storage.objects for insert with check (bucket_id='receipts' and (select auth.uid())::text = split_part(name,'/',1));

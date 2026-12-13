-- Migration 20261212130000
-- إصلاح شامل لسياسات RLS للموظفين + تحسينات الأداء + إصلاح نشر الحالات الطبية
-- ======================================================

-- 1) توحيد الدوال: حذف has_staff_permission القديمة والاعتماد على staff_has_permission
-- (سنبقيهما لعدم كسر أي سياسات قديمة؛ نوحّد عبر alias)
CREATE OR REPLACE FUNCTION private.has_staff_permission(p_permission text)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
  SELECT private.staff_has_permission(p_permission);
$function$;

-- 2) السماح للموظفين بعرض المحافظ (view_payments/review_payments/view_payouts)
DROP POLICY IF EXISTS wallets_owner_or_admin_read ON public.instructor_wallets;
CREATE POLICY wallets_owner_or_admin_or_staff_read ON public.instructor_wallets
FOR SELECT USING (
  instructor_id = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('view_payments')
  OR private.staff_has_permission('review_payments')
  OR private.staff_has_permission('view_payouts')
);

-- 3) السماح للموظفين بعرض طلبات السحب ومعالجتها
DROP POLICY IF EXISTS payout_owner_read ON public.payout_requests;
CREATE POLICY payout_owner_admin_staff_read ON public.payout_requests
FOR SELECT USING (
  instructor_id = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('view_payouts')
  OR private.staff_has_permission('review_payments')
);

DROP POLICY IF EXISTS payout_admin_update ON public.payout_requests;
CREATE POLICY payout_admin_staff_update ON public.payout_requests
FOR UPDATE USING (
  private.is_admin()
  OR private.staff_has_permission('review_payments')
) WITH CHECK (
  private.is_admin()
  OR private.staff_has_permission('review_payments')
);

-- 4) السماح للموظفين بعرض الدورات
DROP POLICY IF EXISTS courses_read_published_or_owner ON public.courses;
CREATE POLICY courses_read_visibility ON public.courses
FOR SELECT USING (
  status = 'published'
  OR instructor_id = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('view_courses')
  OR private.staff_has_permission('review_courses')
  OR private.staff_has_permission('approve_courses')
  OR private.staff_has_permission('manage_courses')
  OR private.staff_has_permission('view_lessons')
  OR private.staff_has_permission('manage_lessons')
  OR private.staff_has_permission('view_instructor_courses')
);

-- سياسة تحديث الدورات للموظفين (اعتماد/رفض)
DROP POLICY IF EXISTS courses_admin_update_safe ON public.courses;
CREATE POLICY courses_admin_staff_update ON public.courses
FOR UPDATE USING (
  private.is_admin()
  OR (
    (private.staff_has_permission('review_courses') OR private.staff_has_permission('approve_courses') OR private.staff_has_permission('manage_courses'))
    AND status IN ('pending_review','rejected','draft')
  )
  OR (instructor_id = auth.uid() AND private.is_active_instructor())
) WITH CHECK (
  private.is_admin()
  OR (
    (private.staff_has_permission('review_courses') OR private.staff_has_permission('approve_courses') OR private.staff_has_permission('manage_courses'))
    AND status IN ('pending_review','rejected','draft','published')
  )
  OR (instructor_id = auth.uid() AND private.is_active_instructor() AND status = ANY (ARRAY['draft','rejected','pending_review','published']))
);

-- 5) مكتبة المعرفة — سماح للموظفين
DROP POLICY IF EXISTS library_items_admin ON public.library_items;
CREATE POLICY library_items_admin ON public.library_items
FOR ALL USING (
  private.is_admin()
  OR private.staff_has_permission('manage_library')
  OR private.staff_has_permission('view_library')
) WITH CHECK (
  private.is_admin()
  OR private.staff_has_permission('manage_library')
);

-- 6) الجلسات المباشرة — سماح للموظفين بالعرض والاعتماد
DROP POLICY IF EXISTS live_sessions_read ON public.live_sessions;
CREATE POLICY live_sessions_read ON public.live_sessions
FOR SELECT USING (
  private.is_admin()
  OR instructor_id = auth.uid()
  OR ((approval_status = 'approved') AND EXISTS (SELECT 1 FROM system_toggles WHERE key='live_enabled' AND is_enabled=true))
  OR private.staff_has_permission('view_live')
  OR private.staff_has_permission('approve_live')
  OR private.staff_has_permission('cancel_live')
  OR private.staff_has_permission('view_attendance')
);

DROP POLICY IF EXISTS live_sessions_update ON public.live_sessions;
CREATE POLICY live_sessions_admin_staff_update ON public.live_sessions
FOR UPDATE USING (
  private.is_admin()
  OR instructor_id = auth.uid()
  OR private.staff_has_permission('approve_live')
  OR private.staff_has_permission('cancel_live')
) WITH CHECK (
  private.is_admin()
  OR instructor_id = auth.uid()
  OR private.staff_has_permission('approve_live')
  OR private.staff_has_permission('cancel_live')
);

-- 7) بلاغات المجتمع
DROP POLICY IF EXISTS community_reports_admin ON public.community_reports;
CREATE POLICY community_reports_admin_staff ON public.community_reports
FOR ALL USING (
  private.is_admin()
  OR reporter_id = auth.uid()
  OR private.staff_has_permission('review_reports')
  OR private.staff_has_permission('moderate_community')
  OR private.staff_has_permission('view_community')
) WITH CHECK (
  private.is_admin()
  OR reporter_id = auth.uid()
  OR private.staff_has_permission('review_reports')
  OR private.staff_has_permission('moderate_community')
);

-- 8) الإعلانات — سماح للموظفين بالعرض فقط (الإدارة فقط تنشر)
-- (لا تغيير — announcements_admin_all كافية حيث _canManageAnnouncements = _isAdmin فقط)

-- 9) الحالات الطبية — إصلاح النشر
DROP POLICY IF EXISTS med_cases_read_published ON public.medical_cases;
CREATE POLICY med_cases_read_published ON public.medical_cases
FOR SELECT USING (
  status = 'published'
  OR created_by = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('view_medical_cases')
  OR private.staff_has_permission('review_medical_cases')
  OR private.staff_has_permission('publish_medical_cases')
  OR private.staff_has_permission('manage_medical_cases')
);

DROP POLICY IF EXISTS med_cases_update_author_admin ON public.medical_cases;
CREATE POLICY med_cases_update_author_admin_staff ON public.medical_cases
FOR UPDATE USING (
  created_by = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('review_medical_cases')
  OR private.staff_has_permission('publish_medical_cases')
  OR private.staff_has_permission('manage_medical_cases')
) WITH CHECK (
  created_by = auth.uid()
  OR private.is_admin()
  OR private.staff_has_permission('review_medical_cases')
  OR private.staff_has_permission('publish_medical_cases')
  OR private.staff_has_permission('manage_medical_cases')
);

DROP POLICY IF EXISTS med_cases_write_instructors ON public.medical_cases;
CREATE POLICY med_cases_write_instructors_staff ON public.medical_cases
FOR INSERT WITH CHECK (
  auth.uid() IS NOT NULL
  AND created_by = auth.uid()
  AND (
    private.is_admin()
    OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'instructor')
    OR private.staff_has_permission('manage_medical_cases')
    OR private.staff_has_permission('publish_medical_cases')
  )
);

-- 10) إعطاء صلاحية تحرير الأرباح للموظفين
CREATE OR REPLACE FUNCTION public.admin_release_instructor_earnings(p_instructor_id uuid, p_amount numeric)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
declare v_pending numeric(14,2);
begin
 if not (private.is_admin() or private.staff_has_permission('review_payments') or private.staff_has_permission('manage_payments')) then
   raise exception 'غير مصرح';
 end if;
 if p_amount is null or p_amount <= 0 then raise exception 'المبلغ غير صالح'; end if;
 select pending_balance into v_pending from public.instructor_wallets where instructor_id=p_instructor_id for update;
 if not found or v_pending < p_amount then raise exception 'الرصيد المعلق غير كافٍ'; end if;
 update public.instructor_wallets set pending_balance=pending_balance-p_amount, available_balance=available_balance+p_amount, updated_at=now() where instructor_id=p_instructor_id;
 insert into public.wallet_transactions(instructor_id,kind,gross_amount,instructor_amount,currency,note)
 select p_instructor_id,'release_credit',p_amount,p_amount,currency,'اعتماد أرباح معلقة بواسطة الإدارة' from public.instructor_wallets where instructor_id=p_instructor_id;
end; $function$;

-- 11) إعطاء صلاحية إيقاف/تفعيل الحسابات محصورة بالإدارة العامة (يبقى is_admin فقط)
-- admin_set_user_status يبقى is_admin only
-- admin_hard_delete_user يبقى is_admin only

-- 12) حذف السياسات المكررة على announcements
DROP POLICY IF EXISTS "Admins manage announcements" ON public.announcements;

-- 13) سجل النشاط للموظفين — إضافة INSERT policy
DROP POLICY IF EXISTS staff_activity_admin_all ON public.staff_activity_log;
CREATE POLICY staff_activity_admin_all ON public.staff_activity_log
FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

CREATE POLICY staff_activity_self_read ON public.staff_activity_log
FOR SELECT USING (
  EXISTS (SELECT 1 FROM staff_members m WHERE m.id = staff_activity_log.staff_id AND m.user_id = auth.uid())
);

-- 14) رواتب الموظفين: إضافة self-read للـ payouts (الموظف يرى طلباته)
-- (موجود بالفعل)

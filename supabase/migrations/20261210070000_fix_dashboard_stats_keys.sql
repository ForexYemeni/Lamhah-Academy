-- Rewrite get_dashboard_stats to return ALL keys used by both the admin home
-- dashboard (user_dashboard_page.dart) and the Super Admin overview page.
-- Previously, keys like total_users, pending_payments, total_revenue,
-- pending_applications, pending_courses were missing — so the admin home
-- showed all zeros even when pending items existed.

CREATE OR REPLACE FUNCTION public.get_dashboard_stats()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO public AS $$
  SELECT jsonb_build_object(
    'users',                             COALESCE((SELECT count(*) FROM public.profiles), 0),
    'total_users',                       COALESCE((SELECT count(*) FROM public.profiles), 0),
    'students',                          COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'student'), 0),
    'instructors',                       COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'instructor' AND account_status = 'active'), 0),
    'total_instructors',                 COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'instructor' AND account_status = 'active'), 0),
    'admins',                            COALESCE((SELECT count(*) FROM public.profiles WHERE role IN ('admin','super_admin')), 0),
    'staff_count',                       COALESCE((SELECT count(*) FROM public.staff_members WHERE is_active = true), 0),
    'staff_members',                     COALESCE((SELECT count(*) FROM public.staff_members WHERE is_active = true), 0),

    'courses',                           COALESCE((SELECT count(*) FROM public.courses), 0),
    'published_courses',                 COALESCE((SELECT count(*) FROM public.courses WHERE status = 'published'), 0),
    'pending_courses',                   COALESCE((SELECT count(*) FROM public.courses WHERE status IN ('draft','pending_review','submitted')), 0),
    'enrollments',                       COALESCE((SELECT count(*) FROM public.enrollments), 0),

    'pending_instructor_applications',   COALESCE((SELECT count(*) FROM public.instructor_applications WHERE status = 'pending'), 0),
    'pending_applications',              COALESCE((SELECT count(*) FROM public.instructor_applications WHERE status = 'pending'), 0),
    'pending_payments',                  COALESCE((SELECT count(*) FROM public.payment_orders WHERE status IN ('pending','under_review')), 0),
    'pending_payouts',                   COALESCE((SELECT count(*) FROM public.payout_requests WHERE status = 'pending'), 0),
    'withdrawals_pending',               COALESCE((SELECT count(*) FROM public.payout_requests WHERE status = 'pending'), 0),
    'pending_salaries',                  COALESCE((SELECT count(*) FROM public.staff_payments WHERE status = 'pending'), 0),
    'community_reports',                 COALESCE((SELECT count(*) FROM public.community_reports WHERE status = 'pending'), 0),

    'revenue',                           COALESCE((SELECT COALESCE(sum(amount), 0) FROM public.payment_orders WHERE status = 'paid'), 0),
    'total_revenue',                     COALESCE((SELECT COALESCE(sum(amount), 0) FROM public.payment_orders WHERE status = 'paid'), 0),
    'payments_count',                    COALESCE((SELECT count(*) FROM public.payment_orders WHERE status = 'paid'), 0),

    'community_posts',                   COALESCE((SELECT count(*) FROM public.community_posts WHERE is_hidden = false), 0),
    'live_sessions',                     COALESCE((SELECT count(*) FROM public.live_sessions WHERE approval_status = 'approved'), 0),
    'library_items',                     COALESCE((SELECT count(*) FROM public.library_items WHERE status = 'published'), 0),
    'library_purchases',                 COALESCE((SELECT count(*) FROM public.library_purchases WHERE status = 'paid'), 0),
    'medical_cases',                     COALESCE((SELECT count(*) FROM public.medical_cases WHERE status = 'published'), 0),
    'atlas_organs',                      COALESCE((SELECT count(*) FROM public.atlas_organs WHERE is_active = true), 0),

    'ai_messages_today',                 COALESCE((SELECT count(*) FROM public.ai_usage_log WHERE success = true AND requested_date = (now() AT TIME ZONE 'UTC')::date), 0),
    'ai_subscriptions',                  COALESCE((SELECT count(*) FROM public.ai_subscriptions WHERE status = 'active'), 0)
  );
$$;

GRANT EXECUTE ON FUNCTION public.get_dashboard_stats() TO authenticated;

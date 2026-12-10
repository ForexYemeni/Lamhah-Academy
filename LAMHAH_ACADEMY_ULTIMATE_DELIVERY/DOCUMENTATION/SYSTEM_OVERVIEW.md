# Lamhah Academy — Ultimate Premium Expansion
# System Overview

## Architecture
- **Frontend:** Flutter (Web + Android APK), Royal Blue/White/Gold luxury UI, full RTL.
- **Backend:** Supabase (Postgres + RLS + Edge Functions + Storage + Auth).
- **State:** Supabase client directly from Flutter; PlatformConfig singleton caches toggles/settings.

## Feature modules (lib/features/)
| Module | File(s) | Toggle key | Default |
|---|---|---|---|
| Auth | auth/auth_pages.dart | — | always on |
| Courses | courses/courses_pages.dart | — | always on |
| Categories | categories/categories_page.dart | — | always on |
| Quizzes | quizzes/quizzes_and_assignments_page.dart | — | always on |
| Certificates | certificates/verify_certificate_page.dart | — | always on |
| Payments + Wallet | payments/payments_and_wallet_page.dart | — | always on |
| Instructor Application | instructor_application/instructor_application_page.dart | — | always on |
| Notifications + Profile | notifications/notifications_and_profile_page.dart | — | always on |
| Dashboard | dashboard/user_dashboard_page.dart | — | always on |
| **Super Admin** | admin/super_admin_page.dart | staff_system_enabled | ON |
| **Staff/RBAC** | staff/staff_pages.dart | staff_system_enabled | ON |
| **Community** | community/community_page.dart | community_enabled | OFF |
| **Live Sessions** | live/live_sessions_page.dart | live_enabled | OFF |
| **Knowledge Library** | library/library_page.dart | library_enabled | OFF |
| **Medical Cases** | medical/medical_cases_page.dart | medical_cases_enabled | ON |
| **Medical Atlas** | medical/medical_atlas_page.dart | atlas_enabled | OFF |
| **Lamhah AI** | ai/ai_pages.dart | ai_enabled | OFF (requires successful test) |

## Database (new tables only)
- Phase 1: system_toggles, staff_roles, staff_members, staff_payments, staff_activity_log.
- Phase 2: community_categories, community_posts, community_comments,
  community_likes, community_reposts, user_blocks, community_reports,
  community_memberships, community_moderation_log,
  live_permissions, live_sessions, live_registrations, live_attendance, live_ratings,
  library_categories, library_items, library_purchases.
- Phase 3: medical_case_categories, medical_cases, medical_case_attempts,
  medical_case_discussions, atlas_systems (11 seeded), atlas_organs,
  atlas_quiz_questions, atlas_quiz_attempts.
- Phase 4: ai_usage_log, ai_daily_usage, ai_subscription_plans (free plan seeded),
  ai_subscriptions, ai_chat_messages.
- platform_settings (extended columns): academy identity + contact + AI config.

## Edge Functions
- **library-access**: signed-URL grantor (private files, entitlement checked server-side).
- **ai-test-connection**: admin-only API connectivity test (toggles ai_connected).
- **ai-chat**: secure AI relay (server-side key, entitlement enforced, usage counted).

## Key design decisions
- Toggle-gated tiles: new features only appear in the dashboard when their toggle is ON.
- All new pages are in separate feature folders; existing files only received additive imports/tiles.
- No service-role key in Flutter; privileged operations use Edge Functions or SECURITY DEFINER SQL.
- Daily message caps enforced both in DB (get_ai_entitlement) and Edge Function (double-check).
- Blocked users' content excluded at RLS level (cannot be bypassed by API).
- Live sessions integrate real providers (Jitsi/YouTube/custom); no fake streaming.
- AI cannot be enabled from UI until a real API ping succeeds (ai_connected flag).

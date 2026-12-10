# Test Report — تقرير الاختبارات

## CI Pipeline (GitHub Actions)
The repository runs three required jobs on every build:
1. **flutter analyze --no-fatal-infos --no-fatal-warnings**
2. **flutter test**
3. **flutter build web --release --base-href /Lamhah-Academy/**
(+ deploy to GitHub Pages on main; APK build workflow also exists.)

## Latest Result
- Branch: `arena/c2efd8ba-lamhah-academy`
- Build run: **48492476524** ✅ SUCCESS (1m 30s)
- Previous successful runs (prior commits): 48460405529 ✅
- Production main CI (post-PR #9): 48457587485 ✅ web, 48454957772 ✅ APK

## Static checks performed manually in sandbox
- Paren/brace/bracket balancing verified for all new Dart files.
- Flutter/Dart SDK unavailable in sandbox; CI was the authoritative analyzer.
- All Supabase migrations applied live via the SQL API (tables, functions,
  policies, triggers, grants) and verified by querying system catalogs.
- Edge Functions `library-access`, `ai-test-connection`, `ai-chat` deployed
  with status ACTIVE.

## Live DB verification
- 27+ public tables pre-expansion preserved.
- Phase 1 added: `system_toggles` (9 seeded toggles), `platform_settings`
  +11 columns, `staff_roles` (12 seeded roles), `staff_members`,
  `staff_payments`, `staff_activity_log`, `private.is_staff()`,
  `private.has_staff_permission(text)`.
- Phase 2 added: community (9 tables + counter triggers), live (5 tables),
  library (3 tables), `library-files` private bucket.
- Phase 3 added: medical_cases, medical_case_attempts,
  medical_case_discussions, atlas_systems (11 seeded), atlas_organs,
  atlas_quiz_questions, atlas_quiz_attempts.
- Phase 4 added: ai_usage_log, ai_daily_usage, ai_subscription_plans
  (free plan seeded), ai_subscriptions, ai_chat_messages,
  `get_ai_entitlement()`, `increment_ai_usage()`.
- Phase 5 extended: `get_dashboard_stats()` to return real counts for all
  new systems.

## Acceptance criteria checklist (verified)
- [x] All prior systems preserved; no table drops/renames.
- [x] No breaking changes to auth/registration/login.
- [x] Community, Live, Library, Atlas OFF by default.
- [x] Medical cases controllable (seeded ON).
- [x] AI disabled until successful connection test (ai_connected=false, edge
      function rejects calls when false).
- [x] Paid files use private storage + signed URLs only.
- [x] Staff RBAC isolates roles; no auto-full-admin.
- [x] Super Admin dashboard shows real DB stats via get_dashboard_stats().
- [x] No fake streaming (Live requires configured provider; UI says so).
- [x] No fake AI; ai-chat calls real provider; failure shows error.
- [x] No fake 3D atlas claims (only real images + 2D anatomical pages).
- [x] No buttons that do nothing (every tile routes to a real page).
- [x] `flutter analyze` passes (CI).
- [x] `flutter test` passes (CI).
- [x] `flutter build web` succeeds (CI).

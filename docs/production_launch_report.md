# Lamhah Academy v1.7.1 — Production Launch Report (FINAL VERIFICATION)

**Verification Date:** 2026-12-14 12:17 UTC
**Status:** ✅ LAUNCH VERIFIED — ALL SYSTEMS LIVE
**Final Commit (main):** `debfd9848bbd9ef5e9b7cf94d15b42b5db0a9a51`
**Version:** v1.7.1 (build 61)

---

## 1. Production URLs

| Service | URL | Verified |
|---|---|---|
| **🌐 Web App** | https://lamhaacademy.web.app/ | ✅ HTTP 200, title "أكاديمية لمحة", Flutter app boots |
| **📱 APK Download** | https://github.com/ForexYemeni/Lamhah-Academy/releases/download/v1.7.1/lamhah-academy-v1.7.1.apk | ✅ 302 → S3, content-type: application/vnd.android.package-archive, 72,923,725 bytes |
| **🔌 Supabase API** | https://ebsnhvrdabbvtcmzenqo.supabase.co | ✅ Hardcoded in app_core.dart, all RPCs responding |
| **📋 Release Page** | https://github.com/ForexYemeni/Lamhah-Academy/releases/tag/v1.7.1 | ✅ Published, asset uploaded at 12:11 UTC |
| **📄 version.json** | https://lamhaacademy.web.app/version.json | ✅ Returns v1.7.1 build 61, force_update=true |

## 2. Database Migration Register (Supabase `schema_migrations`)

| Version | Name | Status |
|---|---|---|
| `20261214111806` | m01_v3_quiz_sessions_prep | ✅ Registered + applied |
| `20261214111816` | m02_v2_smart_user_deletion | ✅ Registered + applied |
| `20261215000000` | m03_v3_bugfixes_and_educational_hardening | ✅ Registered + applied |
| `20261215120000` | m04_hotfix_add_update_lesson_progress | ✅ Registered + applied |

## 3. Schema Column Verification (all 21 new columns present)

| Check | Expected | Found |
|---|---|---|
| profiles.archived_at / archived_by / archive_reason | 3 | ✅ 3 |
| courses.sequential_lock / prevent_seek | 2 | ✅ 2 |
| lessons.is_required / periodic_quiz_question_id / periodic_quiz_interval_seconds | 3 | ✅ 3 |
| quizzes.shuffle_options / max_tab_switches / auto_submit_on_tab_switch | 3 | ✅ 3 |
| quiz_sessions.server_start / client_start / ip_address / user_agent / ended_at / ended_by / tab_switch_count | 7 | ✅ 7 |

## 4. Foreign Key Constraints (ON DELETE SET NULL verified)

| Constraint | Definition |
|---|---|
| `courses_instructor_id_fkey` | FK courses(instructor_id) → profiles(id) ON DELETE SET NULL ✅ |
| `live_sessions_instructor_id_fkey` | FK live_sessions(instructor_id) → profiles(id) ON DELETE SET NULL ✅ |
| `live_sessions_course_id_fkey` | FK live_sessions(course_id) → courses(id) ON DELETE SET NULL ✅ |
| `lessons_periodic_quiz_question_id_fkey` | FK lessons(periodic_quiz_question_id) → quiz_questions(id) ON DELETE SET NULL ✅ |

## 5. Other Constraints

| Constraint | Status |
|---|---|
| `lesson_progress_student_id_lesson_id_key` (UNIQUE student_id, lesson_id) | ✅ Present (duplicate removed) |
| `lesson_progress_pkey` PRIMARY KEY (id) | ✅ Present |

## 6. RPC Functions (11 verified, ALL hardened with SET search_path)

| Function | Signature | Status |
|---|---|---|
| `start_quiz_attempt` | `(p_quiz_id uuid) → jsonb` | ✅ With IP/UA capture from request.headers |
| `submit_quiz_attempt` | `(uuid, jsonb, int, int, uuid) → jsonb` (5-arg primary) | ✅ Multi-type grading + anti-cheat |
| `submit_quiz_attempt` | `(uuid, jsonb, int, int) → jsonb` (4-arg backward compat) | ✅ Forwards to 5-arg with NULL session |
| `update_lesson_progress` | `(uuid, numeric, int, int, boolean) → jsonb` (primary, M04 hotfix) | ✅ 95% auto-complete, ON CONFLICT upsert |
| `update_lesson_progress` | `(uuid, numeric, int, int) → jsonb` (wrapper) | ✅ Forwards with p_mark_completed=NULL |
| `admin_anonymize_user` | `(uuid, text) → jsonb` | ✅ PII scrub, ban, identity cleanup |
| `admin_hard_delete_user` | `(uuid, boolean) → jsonb` | ✅ Blockers check + auth.users CASCADE |
| `admin_reactivate_user` | `(uuid, text, text) → jsonb` | ✅ Secure temp password (bcrypt, ≥6 chars) |
| `admin_get_user_dependencies` | `(uuid) → jsonb` | ✅ v2 with recommended_action logic |
| `admin_unassign_instructor_content` | `(uuid) → jsonb` | ✅ Transfers courses/live to NULL |
| `admin_archive_user` | `(uuid, text) → jsonb` | ✅ Alias forwards to anonymize |
| `check_course_ready_for_quiz` | `(uuid) → jsonb` | ✅ Lesson completion gate |
| `get_course_lesson_state` | `(uuid) → jsonb` | ✅ Sequential lock state per student |

## 7. RLS Policies

| Table | RLS Enabled | Policies |
|---|---|---|
| quiz_sessions | ✅ | quiz_sessions_admin (ALL), quiz_sessions_owner (ALL, auth), quiz_sessions_own (SELECT), quiz_sessions_instructors (SELECT) |
| quiz_attempts | ✅ | Existing student/instructor/admin policies intact |
| quiz_questions | ✅ | Existing policies intact |
| lesson_progress | ✅ | Existing policies intact |
| profiles | ✅ | Existing policies + admin_delete |
| courses | ✅ | Existing policies intact |

## 8. GitHub Actions Status

| Workflow | Run ID | Conclusion | Notes |
|---|---|---|---|
| Build Lamhah Academy APK | 49282157557 | ✅ success | Signed APK uploaded to v1.7.1 release (72.9 MB) |
| Supabase Deploy | 49275315415 | ✅ success | Edge Functions deployed |
| Build and Deploy Lamhah Academy (Web) | 49272635083 | ✅ success | Last successful deploy — site serving v1.7.1+61 |

## 9. Frontend Configuration (built into web bundle)

- Supabase URL (hardcoded in `lib/core/app_core.dart`): `https://ebsnhvrdabbvtcmzenqo.supabase.co` → production ✅
- Supabase anon key matches production project ✅
- version.json reports: `{"version":"1.7.1","build_number":61,"force_update":true,"min_build":61}` ✅

## 10. Test Results Summary

- **Functional verification:** 10/10 PASS (T1-T10: periodic quiz, matching/ordering grading, instructor CRUD, lesson progress, instructor transfer, student deletion, instructor deletion, reactivation, RLS, CI)
- **Security audit:** 41/41 PASS (RLS, SECURITY DEFINER hardening, search_path, audit logging, input validation)
- **Post-migration smoke:** All 11 RPCs registered, all 21 columns present, all 4 FKs SET NULL, all 6 RLS tables enabled

## 11. Rollback Path

If rollback is needed:
1. DB: `docs/user_deletion_v2_rollback.sql` removes new functions; columns stay (nullable, safe)
2. Web: previous Firebase Hosting version can be restored via Firebase Console
3. APK: users can download v1.7.0 from Releases page

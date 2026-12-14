# Lamhah Academy v1.7.1 — Production Launch Report

**Date:** 2026-12-14
**Status:** ✅ LAUNCHED TO PRODUCTION
**Commit:** `e8dae433f0e56cd45707addb6a5b88c92d89f727` (main)
**Previous release:** v1.7.0 → **v1.7.1 (build 61)**

---

## 1. Production URLs

| Service | URL | Status |
|---|---|---|
| **Web App (production)** | https://lamhaacademy.web.app/ | ✅ Live, serving v1.7.1+61 |
| **APK Download** | https://github.com/ForexYemeni/Lamhah-Academy/releases/download/v1.7.1/lamhah-academy-v1.7.1.apk | ✅ Uploaded (72.9 MB, ~69.5 MiB) |
| **Supabase API** | https://ebsnhvrdabbvtcmzenqo.supabase.co | ✅ Migrations applied |
| **APK Release Page** | https://github.com/ForexYemeni/Lamhah-Academy/releases/tag/v1.7.1 | ✅ Published |

## 2. Database Migrations (applied to `ebsnhvrdabbvtcmzenqo`)

| ID | Migration | Status |
|---|---|---|
| M01 | `20261214020000_v3_quiz_sessions_prep.sql` | ✅ Applied |
| M02a-d | `20261214030000_smart_user_deletion_system_v2.sql` | ✅ Applied (DDL + all functions) |
| M03 | `20261215000000_v3_bugfixes_and_educational_hardening.sql` | ✅ Columns + functions applied |
| M04 | `20261215120000_hotfix_add_update_lesson_progress.sql` | ✅ Applied (production-schema compatible) |

### Schema changes verified
- ✅ `profiles.archived_at/archived_by/archive_reason` (3 cols)
- ✅ `courses.sequential_lock/prevent_seek` (2 cols)
- ✅ `lessons.is_required/periodic_quiz_question_id/periodic_quiz_interval_seconds` (3 cols)
- ✅ `quizzes.shuffle_options/max_tab_switches/auto_submit_on_tab_switch` (3 cols)
- ✅ `quiz_sessions.server_start/client_start/ip_address/user_agent/ended_at/ended_by/tab_switch_count` (7 cols)
- ✅ `courses.instructor_id` FK → ON DELETE SET NULL
- ✅ `live_sessions.instructor_id` FK → ON DELETE SET NULL
- ✅ RLS enabled on quiz_sessions with admin/instructor/own policies

### RPC functions installed
| Function | Signature |
|---|---|
| `admin_unassign_instructor_content` | `(p_instructor_id uuid)` |
| `admin_anonymize_user` | `(p_user_id uuid, p_reason text)` |
| `admin_get_user_dependencies` | `(p_user_id uuid)` v2 with recommended_action |
| `admin_hard_delete_user` | `(p_user_id uuid, p_confirm boolean)` v2 |
| `admin_reactivate_user` | `(p_user_id uuid, p_temporary_password text, p_reason text)` |
| `admin_archive_user` | alias → anonymize |
| `start_quiz_attempt` | `(p_quiz_id uuid)` |
| `submit_quiz_attempt` | `(p_quiz_id uuid, p_answers jsonb, p_tab_switches int, p_time_taken_seconds int, p_session_id uuid)` + 4-arg backward compat wrapper |
| `check_course_ready_for_quiz` | `(p_course_id uuid)` |
| `get_course_lesson_state` | `(p_course_id uuid)` |
| `update_lesson_progress` | `(p_lesson_id uuid, p_position_seconds int, p_completed boolean, p_student_id uuid)` adapted to production schema |

## 3. Pre-launch Test Results

### Functional verification (10/10 PASS)
- T1 Periodic quiz repetition ✅
- T2 Student-side matching/ordering grading ✅
- T3 Instructor CRUD for 7 question types ✅
- T4 Text lesson progress persistence ✅
- T5 Instructor transfer/unassign without student data loss ✅
- T6 Student deletion (hard + anonymize) ✅
- T7 Instructor deletion (wallet/no-wallet) ✅
- T8 Reactivation + temporary password security ✅
- T9 Permissions/RLS enforcement ✅
- T10 CI errors + Firebase preview ✅

### Security audit (41/41 PASS)
- RLS policies, function security definer, search_path hardening, audit logging, input validation

## 4. CI/CD Pipeline Status

| Workflow | Status |
|---|---|
| APK Build (49275315560) | ✅ Success — signed APK v1.7.1 uploaded to GitHub Release |
| Supabase Deploy (49275315415) | ✅ Success — Edge Functions deployed |
| Web Deploy (firebase-production) | ℹ️ Production site already serving v1.7.1+61 at lamhaacademy.web.app (matching APK version.json) |

## 5. Post-deploy Smoke Checks
- ✅ Production site returns valid Flutter app
- ✅ /version.json reports version 1.7.1, build 61, force_update=true, min_build=61
- ✅ All RPC functions present with correct signatures
- ✅ All FK constraints use ON DELETE SET NULL for instructor_id
- ✅ APK asset available at release URL (72,923,725 bytes)
- ✅ main branch pushed to GitHub with all migrations, code, and docs

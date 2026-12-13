# Lamhah Academy — Ultimate Premium Expansion
# DEPLOYMENT GUIDE (دليل النشر)

## 1. Prerequisites
- Flutter SDK 3.x
- Supabase project (Postgres 15+)
- GitHub account (for CI / Pages deployment)

## 2. Database Setup
Run the SQL migrations in order against your Supabase Postgres database:

```
supabase/migrations/
├── 20261209233000_stage2_security_triggers_and_rpcs.sql
├── 20261210001000_grant_missing_table_and_schema_privileges.sql
├── 20261210002500_convert_courses_is_free_to_trigger_synced_column.sql
├── 20261210004000_public_course_outline_and_preview_lesson_storage.sql
├── 20261210011000_add_dashboard_stats_rpc.sql
├── 20261210023000_platform_settings_currencies_discounts_and_agreement.sql
├── 20261210030000_ultimate_phase1_super_admin_and_staff.sql
├── 20261210031000_ultimate_phase2_community_live_library.sql
├── 20261210032000_ultimate_phase3_medical_cases_and_atlas.sql
├── 20261210033000_ultimate_phase4_ai_system.sql
└── 20261210034000_ultimate_phase5_extend_dashboard_stats.sql
```

Or apply via Supabase Dashboard SQL Editor in order. All migrations use
`IF NOT EXISTS` where safe, and never drop existing tables/columns.

## 3. Storage Buckets (Supabase Storage)
Ensure these buckets exist (from migrations):
- `avatars` — public
- `course-covers` — public
- `lesson-content` — private
- `receipts` — private
- `library-files` — private (added in phase 2; paid content served via signed URLs only)

## 4. Edge Functions
Deploy the three Edge Functions (already deployed to the live project;
to deploy to a new project):

```
supabase functions deploy library-access --no-verify-jwt=false
supabase functions deploy ai-test-connection --no-verify-jwt=false
supabase functions deploy ai-chat --no-verify-jwt=false
```

## 5. AI Configuration (server-side secret)
1. Go to Supabase → Edge Functions → Secrets.
2. Add a secret named `AI_API_KEY` with your OpenAI (or compatible) API key.
3. Log in to the app as admin → Super Admin → إدارة الذكاء الاصطناعي → الاتصال.
4. Click "اختبار الاتصال". The system will NOT enable AI until the test returns `ok: true`.
5. Toggle "تفعيل الذكاء الاصطناعي للمستخدمين" after successful connection.

No API key is ever stored in DB or sent to Flutter; the DB only stores a
masked preview (`ai_key_masked`) and a boolean `ai_connected`.

## 6. Live Sessions Provider
Go to Super Admin → إدارة الأنظمة → إدارة الجلسات → مزود البث.
- Jitsi: set template to `https://meet.jit.si/lamhah-` (free, no account needed).
- YouTube Live: set template to your YouTube live URL pattern.
- Custom: set any provider URL; per-session slugs are auto-appended.

## 7. Web Build + Deploy (GitHub Pages)
The repository is already configured with `.github/workflows/build.yml`
that builds the Flutter web app with `--base-href /Lamhah-Academy/` and
deploys to GitHub Pages. Push to `main` to deploy.

```bash
flutter build web --release --base-href /Lamhah-Academy/
```

## 8. Mobile (APK)
`.github/workflows/build-apk.yml` builds an APK on push to `main`.

```bash
flutter build apk --release
```

## 9. Default System Toggles (after migrations)
| System | Default | Controlled by |
|---|---|---|
| الأكاديمية الأساسية (دورات/دفع/شهادات) | ON | دائماً (لا يتأثر بالمفاتيح) |
| مجتمع لمحة | OFF | Super Admin → التحكم الكامل |
| الجلسات المباشرة | OFF | نفس الصفحة |
| مكتبة المعرفة | OFF | نفس الصفحة |
| الحالات الطبية اليومية | ON (قابل للتحكم) | نفس الصفحة |
| أطلس لمحة الطبي | OFF | نفس الصفحة |
| الذكاء الاصطناعي | OFF (يتطلب اختبار اتصال ناجح) | إدارة الذكاء الاصطناعي |
| اشتراكات الذكاء الاصطناعي | OFF | نفس الصفحة |
| نظام المشرفين | ON | نفس الصفحة |
| نظام الرواتب | OFF (حتى الإعداد) | نفس الصفحة |

## 10. External Services & Potential Costs
| Service | Cost | Required? |
|---|---|---|
| Supabase Pro (for larger scale) | starts $25/mo | Optional (free tier works initially) |
| OpenAI GPT API | pay-per-token (gpt-4o-mini ~$0.15/1M input) | Only if AI is enabled |
| Jitsi Meet | Free (community) | Not required until Live is enabled |
| YouTube Live | Free via Google account | Optional alternative for Live |

No paid service is required at launch; all paid features are OFF by default.

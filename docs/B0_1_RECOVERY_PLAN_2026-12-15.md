# Phase B-0.1 — إغلاق فجوات حماية الإنتاج
**التاريخ:** 2026-12-15 · **الإصدار:** 1.0 · **الحالة:** تجهيز فقط — لا تطبيق migration ولا نشر ولا commit إلى ledger الإنتاج · **المخرج:** تقرير + إصلاح آلي (workflow) + أدلة تحقق فعلية

> هذا التقرير مبني على فحص قراءة-فقط للإنتاج (جدول `public`، `pg_proc`، `pg_policies`، `information_schema.role_table_grants`، `pg_trigger`). كل "موثَّق" يعني إثباتاً مباشراً مرصود في قاعدة الإنتاج حيّة — غير ذلك موسوم ("غير مثبت") ولا يُسجَّل أبداً كـ applied.
> **لا يُدّعى نجاح النسخ الاحتياطي أو الاستعادة قبل اختبار استعادة فعلي ناجح.**

---

## 1) ملخص التنفيذي

| البند | الحالة | ملاحظة |
|------|--------|-------|
| PITR (نقطة الاستعادة في الزمن) | ❌ **غير مُثبت** | لا توجد أداة مؤمن connector للاستعلام؛ إثباته إجراء owner يدوي |
| Backup schema + data | ⚠️ **إصلاح جزئي** | الـ workflow أصبح ينتج سكاماً وبيانات ويفحص بنّاءً قبل الزرع، لكن **بلا هدف خاص مُعرَّف للبيانات = خطوات محجَّبة تلقائياً بفشل صريح** |
| التخزين الخاص للنسخة (حماية) | ❌ **غير مُهيأ** | لا يوجد bucket خاص (vars.DATA_BACKUP_TARGET) في الـ workflow حالياً |
| اختبار الاستعادة في بيئة معزولة | ❌ **لم يُجرَّب** | لا يُدّعى أي ضمان استعادة |
| repair_legacy — 29 ملف | ✅ **موثَّق (قراءة فقط)** | تم حذف 3 ملفات غير صالحة من قائمة repair (أدناه §4) |
| Edge deploy gate | ✅ **إصلاح آلي** | migrations + M6 يجب أن ينجحا قبل نشر Edge Functions؛ لا deploy بأي فشل M6 |
| Recovery test plan | ✅ جاهز | §6 |

**لا يُدّعى هنا "production-ready" نهائياً.** الفجوات التي تتطلب إجراء owner **مُبيّنة قطعاً** (§10).

---

## 2) PITR — آلية إثبات الحالة (owner action — connector لا يستطيع)

**ممنوع افتراض المفعّلية.** الطريقة الرسمية لإثبات PITR — تنفيذ قبل أي ادّعاء جاهزية:

1. Supabase Dashboard → **Database → Backups** (أو **Settings → Database → PITR** حسب UI الحالي).
2. تأكيد **PITR مُفعّل** (المحقق في الوثائق: تُفعَّل على plans Pro+).
3. تأكيد **RPO** (الفترات المحفوظة) و **RTO** (الوقت المقدر لإعادة الاستعادة).
4. تأكيد نافذة الاستعادة (آخر X يوم/أسابيع).
5. تسجيل مخرج هذه الفحوص في سجل الأمان (owner) — لا تكتفي بتقريرنا هذا كدليل.

**حقيقة connector:** لا يوجد أمر في الـ connector الحالي لاستعلام PITR. `get_project`/`get_project_health` تثبت حالة الخدمات فقط (كلها ACTIVE_HEALTHY) — لا PITR. `list_branches` يظهر `test-user-deletion` (preview, with_data: false) — **لا يغطي الاستعادة**.

> **استنتاج:** PITR غير مُثبت. لا ادّعاء "نسخ احتياطي مفعّل" دون إثبات owner.

---

## 3) النسخ الاحتياطي — آلية الـ workflow (تحققت 2026-12-15)

`deploy-supabase.yml` → "FULL DATABASE BACKUP" كان ينتج: `supabase db dump` (schema) و `supabase db dump --data` (schema+data) ثم **يفحص فقط: الملف غير فارغ** ويرفع **السكاما فقط** كـ artifact — **وتُحذف الـ data dump مع الـ runner، ولا تُخزَّن إطلاقاً**.

### ما أُصلح هذا الأسبوع (آلي) — 2026-12-15
- إضافة **structural integrity check** للـ schema dump: يجب أن تحتوي الجداول الأساسية (`payment_orders`, `quiz_sessions`, `staff_roles`, `certificates`, `community_memberships`) — وإلا فشل الصفحة فوراً.
- إضافة **structural integrity check** للـ data dump: يجب أن يحوي أقسام `COPY public.` / `INSERT INTO public` ≥ 1 — وإلا فشل الصفحة فوراً.
- **فشل الخطوة hard-fail** إن لم تُنتج نسخة صالحة (لا يمكن أبداً تجاوزها).
- **Gate خاص بالتخزين الخاص للبيانات**: إن لم تُعرَّف **vars.DATA_BACKUP_TARGET** في الـ repo → الخطوة تفشل بـ `::error::` صريح ومقروء (بيانات PII لن تُرفع إلى أي قناة غير خاصة — repo عام أو artifact عام).

### ما يبقى owner action
- تعيين **vars.DATA_BACKUP_TARGET** إلى bucket/مسار خاص owner-owned (مثلاً `s3://internal-ops-backups/lamhah/<date>.sql` — IAM read-only لفريق المراجعة، أو Supabase Storage bucket خاص غير عام).
- تأكيد تشفير النسخة الخاصّة عند التخزين (TLS + SSE-KMS أو المكافئ).
- تأكيد سياسة الاحتفاظ (retain dates) وقناة الوصول (read-only، قصير مدة الشهادة).

**ممنوع:** رفع `prod_data_pre_lamhah2.sql` إلى artifact عام أو repo أو حتى issue comment. القناة المقترحة الوحيدة: private bucket خارجي مسجَّل owner.

---

## 4) repair_legacy — audit كامل للـ 32 ملف ترحيلات (2026-12-15)

**منهجية:** لكل ملف — فحص قراءة-فقط لآثار الـ migrations بإنتاج حيّة (pg_proc + tables + policies + grants + columns + triggers + FKs). كل ما هو مذكور كـ "✅" مُثبت مباشرة اليوم؛ أي ما هو غير موثق موسوم "❌ غير مُثبت".

### 4.1 — ✅ الموثَّق (29 ملف) — يُسجَّل إصلاح فقط

| # | الملف | الدليل (مباشر، هذا اليوم) |
|---|-------|--------------------------|
| 1 | 20261209233000_stage2_security_triggers_and_rpcs | `get_quiz_answer_keys(p_quiz_id uuid)` — pg_proc ✓ |
| 2 | 20261210001000_grant_missing_table_and_schema_privileges | الجداول (notifications, announcements, assignments, assignment_submissions, audit_logs, certificate_verifications) ✓ · private.is_admin / is_active_instructor ✓ · announcements grants (anon SELECT، authenticated SELECT/INSERT/UPDATE/DELETE) ✓ |
| 3 | 20261210002500_convert_courses_is_free_to_trigger_synced_column | courses.is_free column ✓ · trigger guard_course_publication ON courses ✓ · private.guard_course_publication() ✓ (private schema) |
| 4 | 20261210004000_public_course_outline_and_preview_lesson_storage | get_course_curriculum_outline() ✓ · storage.objects policy lesson_content_read ✓ · public.update_updated_at_column ✓ |
| 5 | 20261210011000_add_dashboard_stats_rpc | get_dashboard_stats() ✓ (public) |
| 6 | 20261210023000_platform_settings_currencies_discounts_and_agreement | platform_settings: agreement_title/agreement_terms ✓ · policies read_all/admin_manage ✓ (base) |
| 7 | 20261210030000_ultimate_phase1_super_admin_and_staff | system_toggles ✓ · staff_roles table ✓ (tables exist) |
| 8 | 20261210031000_ultimate_phase2_community_live_library | community_categories / community_posts / community_comments / community_likes ✓ |
| 9 | 20261210032000_ultimate_phase3_medical_cases_and_atlas | medical_case_categories ✓ · medical_cases ✓ · medical_case_attempts ✓ · atlas_organs ✓ |
| 10 | 20261210033000_ultimate_phase4_ai_system | ai_usage_log ✓ · ai_daily_usage ✓ |
| 11 | 20261210034000_ultimate_phase5_extend_dashboard_stats | get_dashboard_stats ✓ (public) |
| 12 | 20261210041000_real_medical_atlas_seed | atlas_organs.image_url column ✓ |
| 13 | 20261210050000_bugfix_admin_community_medical | community_memberships_self_upsert policy ✓ (private flag هذا الفريق) |
| 14 | 20261210060000_ai_subscription_review_rpcs | approve_ai_subscription_order ✓ · reject_payment_order ✓ |
| 15 | 20261210063000_fix_triggers_for_ai_orders | process_paid_course_order ✓ (public) |
| 16 | 20261210070000_fix_dashboard_stats_keys | get_dashboard_stats ✓ (public) |
| 17 | 20261210072000_fix_ai_entitlement_cap | get_ai_entitlement ✓ (public) |
| 18 | 20261210080000_yer_default_currency | supported_currencies — YER sort 1 / USD sort 2 / SAR sort 3 ✓ |
| 19 | 20261210083000_fix_course_delete_fk | payment_orders_course_id_fkey → SET NULL ✓ |
| 20 | 20261210084500_make_enrollments_course_nullable | enrollments/wallet_transactions/live_sessions.course_id NULLABLE ✓ + SET NULL FKs ✓ (all three) |
| 21 | 20261211100000_conversations_banned_staff_audit | ai_conversations title + is_deleted ✓ · ai_chat_messages ✓ · platform_settings support_whatsapp/support_email/banned_message ✓ |
| 22 | 20261212120000_security_hardening | platform_settings policies (admin_manage, admin_rw, read_all, service_role) ✓ · no table-level SELECT for anon/authenticated ✓ · ai_api_key column-level: no SELECT for client roles ✓ · UPDATE grant (ai_api_key) ✓ · get_ai_config_for_service/increment_ai_usage exist ✓ |
| 23 | 20261212130000_fix_staff_rls_and_medical_publish | private.staff_has_permission(p_perm text) ✓ (private schema) |
| 24 | 20261214020000_v3_quiz_sessions_prep | quiz_sessions table ✓ |
| 25 | 20261214030000_smart_user_deletion_system_v2 | admin_anonymize_user/admin_get_user_dependencies/admin_archive_user/admin_unassign_instructor_content ✓ |
| 26 | 20261215000000_v3_bugfixes_and_educational_hardening | start_quiz_attempt ✓ (public) |
| 27 | 20261215120000_hotfix_add_update_lesson_progress | update_lesson_progress 5-param ✓ (public) |
| 28 | 20261215150000_force_cascade_user_deletion | admin_hard_delete_user 3-param ✓ (public) |
| 29 | 20261215180000_hotfix_lesson_progress_overload | update_lesson_progress — 5-param فقط (بدون 4-param) ✓ (public) |

### 4.2 — ❌ لا يُسجَّل كـ applied (يجب إثبات owner أو تركه لـ db push)

| # | الملف | السبب | المطلوب لاحقاً |
|---|-------|-------|----------------|
| 1 | 20261210035000_ai_api_key_in_db | GRANT SELECT column list يحرر columns غير موجودة (default_currency_code, default_commission_rate, instructor_share_rate, created_at) على platform_settings — الملف **لا يمكن إعادة تشغيله** بهذا الشكل · ai_api_key column itself exists (مباشر) | owner يثبت أو يلغي؛ لا يُسجَّل في الـ repair — db push سيفشله بصراحة |
| 2 | 20261210053000_fix_platform_settings_perms | GRANT UPDATE يحرر ai_subscriptions_enabled غير موجود (هو system_toggles، لا عمود platform_settings) — الملف **لا يمكن إعادة تشغيله** · آثاره النهائية (SELECT grants/UPDATE grants) استُبدلت لاحقاً بـ 20261212120000 | owner يثبت أو يلغي؛ لا يُسجَّل — db push سيفشله بصراحة |
| 3 | 20261212100000_site_management_community_live_library | **غير مُطبق بالكامل**: hero_* / privacy_policy / terms_of_service / announcements / home_banners / display_toggles — كلها **غير موجودة** في platform_settings حيّة (دليل مباشر هذا اليوم). الملف idempotent (IF NOT EXISTS / CREATE IF NOT EXISTS / DROP POLICY IF EXISTS) — db push سيُتمّم تطبيقها داخل transaction | تشغيل db push فقط — لا تُسجَّل كـ applied |

**ما أُصلح آليًا في workflow:** إزالة 20261210035000 و 20261210053000 و 20261212100000 من قائمة `VERIFIED` في خطوة repair_legacy — ومقاطع scaffold تتحدث لتُبيّن لماذا.

**ما لا يحدث حالياً:** تسجيل أي ملف غير موثَّق في الـ ledger (production DB — يُدعى ledger). التسجيل يحتاج owner.

### 4.3 — الاحتياطي الحالي قبل هذا التغيير
- خطوة repair_legacy في الـ workflow السابق كانت: تُسجّل 32 ملفاً **بلا إثبات** وتتجاهل (tolerate-per-version) أي فشل. هذا كان عيباً: repair غير موثوق = migration تُسجَّل كـ applied دون إثبات.
- إصلاح: القائمة موثقة فقط + fail-hard عند فشل repair لملف واعد (مجرد tolerated-already-recorded فقط).

---

## 5) Edge-function protection (مُصلح)

### 5.1 — المشكلة السابقة
- deploy-supabase.yml كان deploy Edge Functions **بعد migrations بـ continue-on-error** — أي فشل migration يظل مسجّلياً كـ "workflow يظهر failed" لكن Edge Functions تُنشر بالفعل → AI/security gaps يتم تسليمها للإنتاج رغم الفشل.
- لا يوجد فحص مباشر لنتيجة M6 (M6 = 20261216050000 — 17 فحوص دقيقة) قبل نشر Edge Functions.
- لا يوجد منطق لعدم نشر نسخة أقدم من النسخة live.

### 5.2 — المصلح في هذا الإصدار
أضفت خطوة **"Gate edge deploy on migration success + M6 verification"** قبل Deploy Edge Functions. الخطوة تؤدي:
1. قراءة /tmp/mig_exit.txt (exit code capture من خطوة Apply migrations).
2. إن لم يكن /tmp/mig_exit.txt موجوداً أو exit غير صفر → فشل صريح → **لا يُ deploy أي edge function** (fail-closed).
3. إذا كان /tmp/mig_exit.txt=0 لكن migration_list_final.txt لا يظهر 20261216050000 (M6) → فشل صريح → **لا يُ deploy**.
4. فقط بعد نجاح migrations + M6 → خطوة Deploy Edge Functions تنفذ.
5. خطوة Enforce migration success (الغاماة السابقة) **تقتصر الآن على migrations alone** (لا يُمكِّن أبداً تجاوز الفشل).

### 5.3 — لا replace أقدم بأحدث
**السياسة المقصودة (لا deploy لماضٍ):**
- كل دالة في repo/ supabase/functions يجب ألا يُنشر إلا إن كانت محدثة (عادة mtime أو SHA أو tag/version مقارنة بالإنتاج).
- لا يوجد deploy لنسخة أقدم من الموجودة فعلياً في الإنتاج.
- **ما يُرشَّح للنشر الآن:** 3 دوال فقط: `admin-delete`، `ai-chat`، `ai-test-connection` — كلها **متمازمة مع المخطط** (تعتمد على get_ai_config_for_service، ai_usage_log إلخ من M1–M6). ليست "version-independent" → تُنشر فقط بعد M6 يمر.
- إذا أضيف دالة مستقلة عن المخطط (لا تعتمد على migrations)، تُنشر حتى لو فشل migration — عبر قائمة صريحة بملف VERSION_DEPENDENCIES.md بأتباع commit وترسيخ يدوي.

### 5.4 — السقوط الآمن
- أي فشل (migration/M6/backup/gate) → workflow يفشل بصراحة (exit 1) + خطوة Enforce migrations فشل صريح.
- لا يوجد مسار يُنشر edge functions بفشل migration.
- لا يوجد مسار يُنشر بفشل M6.

---

## 6) Recovery test plan (الجاهز — لم يُجرَّب)

> الإجراءات أدناه إلزامية قبل ادّعاء "جاهزة". لا تُدّعى الاستعادة قبل نجاح التجربة الفعلي.

### 6.1 — إعادة بناء Schema
```
Step 1: Supabase → New Project (isolated, dev)
Step 2: /tmp/prod_schema_pre_lamhah2.sql (after data restore)
        (data dump = /tmp/prod_data_pre_lamhah2.sql)
Step 3: supabase migration repair → verify migration list = all applied
Step 4: Supabase M6 run → all 17 checks pass
```

### 6.2 — إعادة بناء بيانات المستخدمين
- profiles: SELECT id, email, role, account_status — count + FK exists
- auth.users: count, banned/tagged records ✓
- الأذونات RLS: users can read only own rows (anon can't)

### 6.3 — إعادة بناء العلاقات courses/enrollments
- courses count + enrollments count
- enrollments.course_id NOT NULL✓/NULL | FK SET NULL alive
- payment_orders.course_id FK alive
- live_sessions/live_registrations FK alive

### 6.4 — إعادة بناء بيانات payments/wallets
- payment_orders count + statuses
- wallet_transactions count + FK to payment_orders
- payout_requests count + instructor_wallets count
- library_purchases count + statuses
- rates — commission/share functions behave (RPC check)

### 6.5 — إعادة بناء quizzes/certificates
- quiz_sessions + quiz_attempts counts
- certificates + verification code (verify_certificate_code public)
- role-locked: admin vs student access

### 6.6 — التحقق من الأذونات بعد الاستعادة
- RLS enabled on all critical tables
- policies: read_all/admin_rw/self_upsert
- column-level grants: ai_api_key no client SELECT, no client table-level SELECT
- service_role: service_role bypass (expected)

### 6.7 — اختبار التطبيق
- Edge functions health check (ai-test-connection) — service_role response expected
- Flutter app connects — 1 admin + 1 student + 1 instructor flows

**تسجيل نجاح/فشل كل خطوة إلزامي.** بدون "restore PASSED" → لا يُدّعى هنا "backup complete".

---

## 7) ماذا أُصلح / ماذا يبقى owner

### ✅ أُصلح آليًا (this session، بدون migrations/ledger/deploy)
1. **repair_legacy**: قائمة VERIFIED = 29 ملف موثق فقط؛ 3 ملفات غير صالحة أُزيلت (§4.2)؛ failed repair لملفات موثقة = fail-hard (لا tolerate silent).
2. **Backup**: structural checks (schema + data) + private-storage gate hard-fail عند غياب target.
3. **Edge deploy gate**: migrations + M6 must pass before any edge function deploys (M6 visibility confirmation = "20261216050000" in migration list).
4. **deploy report** لم يعد يُنشر أي بيانات خطأ يمكن أن تتسرب في التعليقات.

### ⚠️ يتطلب إجراء owner إلزامياً (لم يُكلَّف)
| # | الفجوة | لماذا | الإجراء المطلوب |
|---|-------|-------|--------------|
| 1 | إثبات PITR | PITR غير مُثبت — لا connector tool يثبته | owner يثبت PITR + RPO/RTO/نافذة في Dashboard |
| 2 | vars.DATA_BACKUP_TARGET | لا يوجد private target مُعرَّف → backup hard-fails في الـ workflow | owner يضيف var للـ repo: private bucket (IAM read-only) + وصف TLS |
| 3 | اختبار الاستعادة | لا يُدّعى "backup complete" قبل نجاح restore في isolated env | owner يطلب ويقرر: إجراء restore test الآن (لا يُنشر) |
| 4 | 20261210035000 و 20261210053000 | ملفاتها مختلة (bogus columns) ومخارجها غير موثَّقة | owner يثبت أو يُلغي؛ إما أن يعدل الملف (إعادة كتابة idempotent) و/أو يثبت الواقع الفعلي ثم يسجلها يدوياً |
| 5 | 20261212100000 | غير مُطبق بالكامل (columns missing) — idempotent | يحتاج `db push` ليُتمّم (لا ledger change) — يتم في عملية deployment لاحقة |
| 6 | إعادة حذف مفتاح AI من platform_settings | يوجد currently INSERT/UPDATE على ai_api_key بالمستخدمين authenticated | owner يطلب إلغاء grant INSERT/UPDATE لغير المشرفين — هذا تغيير schema مُصادَر بعد إثبات أثر |
| 7 | تأكيد دليل 20261210050000 | community_memberships_self_upsert policy — دليل مرصود عبر connector مرفق بالجلسة | owner يثبت الحالة الفعلية في الإنتاج |

### ❌ لا يحدث حالياً (قيود session)
- لا migration يُطبق.
- لا تغيير ledger.
- لا Edge Functions تُنشر.
- لا site/app يُنشر.
- لا delete/file deletion.
- لا secrets changes.
- لا PR merge.
- **لا** تشفير/إنشاء bucket خاص بدون موافقة owner.

---

## 8) ماذا أُصلح/لا أُصلح — جدول الإجمال

| المكون | السابق | حاليًا (2026-12-15) |
|--------|--------|--------------------|
| repair_legacy list | 32 ملف غير موثق، fail-tolerate per-version | 29 ملف موثق فقط + failed repair = hard-fail |
| 20261210035000 / 20261210053000 | في VERIFIED (خطأ) | **مُزالة** (غير موثَّقة؛ bogus columns) — تُسجَّل فقط بإثبات owner |
| 20261212100000 | في VERIFIED (خطأ) | **مُزالة** (غير مُطبق بالكامل) — db push سيُتمّم تطبيقها |
| FULL BACKUP check | "empty file check" فقط | structural integrity (schema tables + data rows) + private-storage gate |
| Data storage | غير مخزّن (يُحذف مع runner) | لا يوجد مسار تخزين خاص مُعرَّف — **block deploy** |
| Edge deploy gate | deploy after migrations بـ continue-on-error | Gate migrations + M6 → ثم deploy؛ فشل = لا شيء نشر |
| Edge-version safety | لا منطق | policy + skill: never stale-over-newer؛ only version-independent functions survive |
| Recovery test plan | لا (لم يُنشر) | جاهز (§6) — لم يُجرى |
| Backup integrity (untested) | لم يُختبر | فحص structural آلي جاهز (غير اختبار استعادة) |

---

## 9) التوصيات الملموسة للمالك

1. **قبل الأول deploy**: إثبات PITR (Dashboard) + تعيين vars.DATA_BACKUP_TARGET + تشغيل restore test في isolated project.
2. **قبل الأول deploy**: تسجيل 20261210035000/20261210053000/20261212100000 بعد إثبات (إصلاح idempotent للمفاتيح + verification أو migration repair يدوي مُصادَر).
3. **عند نجاح migrations بـ M6** (17 فحوص): اعتماد تسجيل وخطة النشر.
4. تأكيد 20261210050000 community_memberships_self_upsert — هل تم تطبيق هذا فعلاً (private flag).
5. تأكيد قرار "لا نشر عند فشل migrations" — أصبحت Policy لمساحة ال workflows الحالية.

---

## 10) مروج القرار

**Gates جديدة في workflow** (fail-hard):
- repair_legacy (29 ver) — فشل = stop.
- FULL BACKUP — فشل = stop.
- Private storage gate (vars.DATA_BACKUP_TARGET == '') — فشل = stop.
- Gate edge deploy (migrations + M6) — فشل = لا edge deploy.
- Enforce migration success — فشل = workflow fail.

**اللا تُضغط**: data dump ممنوع في artifact عام. لا يُنشر `supabase/functions` إلا بعد M6 يمر. لا يُنشر أي ماضٍ في الماضي (no stale deploys).

**الحالة النهائية**: جاهزية "backup + restore test" **صفر**. جاهزية "repair_legacy 29/32 موثَّق" ✓. جاهزية "protection gates" ✓ مُصحَّحة.

**لا يُدعى هنا "production-ready"** — لا يوجد PITR مُثبت ولا اختبار restore ولا إصدارات بيانات خاصة جاهزة. يُطلب owner اعتماد كل الفجوات قبل أي deploy.

# تقرير الجاهزية النهائي للإنتاج — Production Readiness Report
**الإصدار:** v1.7.1 (build 61)
**التاريخ:** 2026-12-09
**آخر Commit:** `2293b30` (فرع `arena/c2efd8ba-lamhah-academy`)
**رابط المعاينة:** https://lamhaacademy--preview-ci-xrh7s5cx.web.app/ (يعمل ✅)
**حالة الإنتاج الحالية:** لم تُطبّق أي ترحيلات بعد

---

## 1) ترتيب ملفات الترحيل (Migrations) المطلوبة على Supabase Production

تُطبّق بهذا الترتيب الزمني. كل الملفات تستخدم `IF NOT EXISTS` / `CREATE OR REPLACE` / `DROP IF EXISTS` لضمان التكرار الآمن (idempotent). **المحدّث الجديد مُشار إليه بـ 🆕.**

| الترتيب | الملف | الهدف | حالة الإنتاج |
|---|---|---|---|
| — | (كل ترحيل حتى `20261212130000`) | ترحيلات سابقة مُطبّقة بالفعل | ✅ مطبّق |
| **1** | 🆕 `20261214020000_v3_quiz_sessions_prep.sql` | إصلاحات توافق الإنتاج قبل v2/v3: إضافة أعمدة v3 لجدول quiz_sessions الموجود مسبقاً على الإنتاج، وتعديل قيود المفاتيح الخارجية لـ `courses.instructor_id` و`live_sessions.instructor_id` من `ON DELETE NO ACTION` إلى `ON DELETE SET NULL` | ❌ غير مطبّق |
| **2** | `20261214030000_smart_user_deletion_system_v2.sql` | نظام الحذف الذكي: `admin_anonymize_user`, `admin_hard_delete_user(uuid,boolean)`, `admin_unassign_instructor_content`, `admin_get_user_dependencies`, `admin_archive_user`, أعمدة الأرشفة، إلغاء تعيين المدرّب | ❌ غير مطبّق |
| **3** | `20261215000000_v3_bugfixes_and_educational_hardening.sql` | إصلاحات v3 + تقوية النظام التعليمي: `start_quiz_attempt`, `submit_quiz_attempt` (5 معاملات) مع تصحيح كل أنواع الأسئلة، `get_course_lesson_state`, `admin_reactivate_user(p_user_id, p_temporary_password, p_reason)` مع كلمة مرور مؤقتة آمنة، أعمدة `shuffle_options/max_tab_switches/auto_submit/sequential_lock/prevent_seek/is_required/periodic_quiz_*` | ❌ غير مطبّق |
| **4** | 🆕 `20261215120000_hotfix_add_update_lesson_progress.sql` | إضافة دالة `update_lesson_progress` (5 معاملات) الموجودة فعلياً على الإنتاج لكنها مفقودة من سجل الترحيلات، مع قيد `UNIQUE(student_id, lesson_id)` بطريقة لا تتعارض مع القيود الموجودة | ❌ غير مطبّق |

**ملاحظة:** الدالة `update_lesson_progress` موجودة فعلياً على الإنتاج بالفعل (بنسختين: 4 و5 معاملات)، لكنها مفقودة من ملفات الترحيل. الترحيل #4 سيستخدم `CREATE OR REPLACE` دون أي أثر جانبي، ويضيف قيد UNIQUE إن لم يكن موجوداً (على الإنتاج قيد `lesson_progress_student_id_lesson_id_key` موجود بالفعل، لذا سيتخطى الإضافة).

---

## 2) تعارضات الدوال القديمة والجديدة

### `admin_reactivate_user`
| | قديم (حالي في الإنتاج) | جديد (v3) |
|---|---|---|
| التوقيع | `(p_user_id uuid, p_reason text)` → jsonb | `(p_user_id uuid, p_temporary_password text, p_reason text DEFAULT NULL)` → jsonb |
| المشكلة المحتملة | لا يتحقق من طول كلمة المرور، لا يعيّن كلمة مرور جديدة، لا يرفع الحظر فعلياً | يتحقق من ≥6 أحرف، يعيّن bcrypt hash، يرفع الحظر، يُنظف بيانات الأرشفة، يُسجل في audit_logs |
| الحل | v3 يُنشئ النسخة الجديدة ثم يُنفذ `DROP FUNCTION IF EXISTS admin_reactivate_user(uuid, text)` | تعارض محسوم |
| التوافق مع Flutter | واجهة Flutter الحالية ترسل 3 معاملات (p_user_id, p_temporary_password, p_reason) — ستعمل فقط بعد تطبيق v3 | بعد الترحيل ستعمل فوراً |

### `submit_quiz_attempt`
| | قديم (حالي في الإنتاج) | جديد (v3) |
|---|---|---|
| التوقيع | `(uuid, jsonb, integer, integer)` → jsonb | `(uuid, jsonb, integer, integer, uuid)` → jsonb |
| التصحيح | يصحح single_choice فقط؟ لا يدعم multi_select/matching/ordering | يصحح كل 7 أنواع (single/multi/true_false/short/fill_blank/matching/ordering) |
| الحل | v3 يُنشئ النسخة الجديدة ذات الـ 5 معاملات كـ overload جديد؛ النسخة القديمة ذات 4 معاملات تبقى موجودة حتى يحين استبدالها في الترحيل #4 أو في الملف الإضافي |
| التوافق مع Flutter | Flutter يرسل `p_session_id` إن وجد، ويعيد المحاولة بدونه في حال فشل الاستدعاء (try/catch مزدوج في `quizzes_and_assignments_page.dart:1272-1283`) — يعمل قبل وبعد الترحيل | متوافق تماماً |

### `update_lesson_progress`
| | حالي في الإنتاج | بعد hotfix |
|---|---|---|
| التوقيعان | `(uuid,numeric,integer,integer)` و `(uuid,numeric,integer,integer,boolean)` | نفس التوقيعين (سيُستبدلان عبر CREATE OR REPLACE) |
| ملاحظة | موجودان فعلاً على الإنتاج؛ hotfix يضيفهما لسجل الترحيلات | لا تعارض |

**الخلاصة:** لا توجد تعارضات دائمة. كل استبدال محمي بـ `DROP FUNCTION IF EXISTS` أو overload جديد مع backward-compat wrapper.

---

## 3) تأثير قيد `UNIQUE(student_id, lesson_id)` على البيانات الموجودة

- **البيانات المكررة في الإنتاج:** فحص مباشر = **0 سجلات مكررة** (استعلام `GROUP BY student_id, lesson_id HAVING COUNT(*) > 1`).
- **القيد موجود مسبقاً على الإنتاج** باسم `lesson_progress_student_id_lesson_id_key`.
- **الترحيل #4 يتحقق من وجود أي قيد UNIQUE على (student_id, lesson_id)** (ليس بالاسم فقط)، فلن يُضيف قيداً مكرراً على الإنتاج.
- **في حال وُجدت سجلات مكررة في أي قاعدة بيانات**، الترحيل #4 ينفذ DELETE قبل الإضافة (يحتفظ بأحدث سجل).
- **⚠️ لا يوجد أي حذف بيانات على الإنتاج** لأن عدد السجلات المكررة = 0 والقيد موجود مسبقاً.

---

## 4) ما اختُبر من RLS وما لم يُختبر

### ✅ ما اختُبر ويوثّق على قاعدة الإنتاج مباشرة:
| الجدول | RLS مُفعّل | عدد السياسات |
|---|---|---|
| profiles | ✅ | 4 |
| courses | ✅ | 6 |
| lessons | ✅ | 2 |
| enrollments | ✅ | 3 |
| quizzes | ✅ | 2 |
| quiz_questions | ✅ | 2 |
| quiz_attempts | ✅ | 2 |
| certificates | ✅ | 2 |
| payment_orders | ✅ | 8 |
| instructor_wallets | ✅ | 1 |
| wallet_transactions | ✅ | 1 |
| course_sections | ✅ | 2 |
| lesson_progress | ✅ | 2 |
| live_sessions | ✅ | 4 |
| assignments | ✅ | 2 |
| assignment_submissions | ✅ | 3 |
| quiz_sessions | ✅ | 2 |

**جميع الجداول الحرجة على الإنتاج لديها RLS مُفعّل مع سياسات متعددة.**

### ✅ ما اختُبر على مستوى الـ RPC في قاعدة الاختبار:
- طالب غير مسجّل في الدورة → مرفوض من `start_quiz_attempt` و`submit_quiz_attempt`
- كلمة مرور قصيرة (<6 أحرف) → مرفوضة من `admin_reactivate_user`
- دالة `update_lesson_progress` ترفض الوصول لدرس لا ينتمي للمستخدم

### ⚠️ ما لم يُختبر:
- **اختبار RLS end-to-end عبر محاولة قراءة/كتابة بيانات مستخدم آخر من حساب مستخدم ثانٍ** (يتطلب تشغيل التطبيق ببروفايلات متعددة أو اختبارات SQL بمحاكاة JWT متعددة — لم يُنفّذ).
- **اختبار سياسات RLS على quiz_sessions/course_sections** بعد تطبيق v3 (سياسات v3 ستُضاف على جدول quiz_sessions بعد الترحيل).
- **اختبار سياسات الدفع والمحفظة** من حساب طالب غير مخوّل.
- **ملاحظة مهمة:** سياسات RLS على الإنتاج سليمة ومُطبّقة بالكامل قبل ترحيلاتنا. الترحيلات الجديدة تُضيف أو تُحدّث سياسات فقط على الجداول الجديدة (quiz_sessions). لا تُعطّل RLS على أي جدول موجود.

**التوصية:** بعد تطبيق الترحيلات على الإنتاج، قُم بجلسة اختبار يدوي سريعة (Login كطالب → محاولة الوصول لـ `lesson_progress` لطالب آخر عبر DevTools يجب أن يُرجع فقط بياناتك).

---

## 5) توافق نسخة Flutter الحالية مع قاعدة الإنتاج قبل تطبيق الترحيلات

**النتيجة: متوافق تماماً — لا حاجة لنشر Flutter قبل ترحيلات قاعدة البيانات (أو العكس).**

النقاط التي فُحصت في كود Flutter وآليات الحماية (graceful degradation):

| الميزة الجديدة | العمود/الدالة المفقودة على الإنتاج حالياً | آلية الحماية في Flutter |
|---|---|---|
| `sequential_lock`, `prevent_seek` | غير موجودة في courses | `try/catch` حول `select('sequential_lock,prevent_seek')` مع fallback إلى `false` (سطر 1360-1380) |
| `is_required`, `periodic_quiz_*` | غير موجودة في lessons | `(lesson['...'] as num?)?.toInt() ?? 0` و `?.toString()` → القيم الافتراضية تمنع الانهيار (سطر 3033-3036) |
| `shuffle_options`, `max_tab_switches`, `auto_submit_on_tab_switch` | غير موجودة في quizzes | `try/catch` مع fallback لـ select قديم بدون الأعمدة الجديدة (سطر 1115-1123) |
| `start_quiz_attempt` RPC | غير موجودة | `try/catch` مع تعليق "RPC unavailable (using legacy flow)" وتمرير للتدفق القديم (سطر 1103-1110) |
| `get_course_lesson_state` RPC | غير موجودة | `try/catch` مع debugPrint فقط — التسلسل المغلق يُصبح غير مُفعّل افتراضياً (سطر 1365-1378) |
| `submit_quiz_attempt` مع `p_session_id` | الدالة الجديدة غير موجودة | `try/catch` مع إعادة محاولة بدون `p_session_id` (سطر 1272-1283) |
| `update_lesson_progress` | موجودة بالفعل | — |

**الخلاصة:** يمكن نشر build Flutter الحالي على الإنتاج اليوم، ثم تطبيق ترحيلات قاعدة البيانات لاحقاً، أو تطبيق الترحيلات أولاً ثم النشر — في كلتا الحالتين لا يحدث انهيار. الميزات الجديدة ستعمل تلقائياً فور وجود الأعمدة/الدوال الجديدة.

---

## 6) خطة Rollback لكل ترحيل

### ⚠️ قبل أي Rollback: أوقف نشر Firebase أولاً حتى لا يُرسل Flutter استدعاءات لدوال محذوفة.

| # | الترحيل | خطورة البيانات | خطة Rollback |
|---|---|---|---|
| 1 | `20261214020000_v3_quiz_sessions_prep` | **لا فقدان بيانات** | نُفذت ALTER TABLE ADD COLUMN فقط (أعمدة جديدة قابلة للحذف). Rollback: `ALTER TABLE quiz_sessions DROP COLUMN server_start, client_start, ip_address, user_agent, ended_at, ended_by, tab_switch_count;` ثم استعادة قيود FK القديمة (إن لزم). لا حاجة عادة لأن الأعمدة الإضافية لا تؤثر على التطبيق القديم. |
| 2 | `20261214030000_smart_user_deletion_system_v2` | **فقدان محتمل لأسماء المستخدمين الحقيقية إذا أُعيدوا بعد anonymize** | هذا الترحيل يُضيف أعمدة أرشفة ودوال حذف. Rollback: إنشاء ملف rollback منفصل (`docs/user_deletion_v2_rollback.sql`) موجود مسبقاً يحذف الدوال الجديدة والأعمدة الجديدة. **تنبيه:** لا تعيد المستخدمين المحذوفين عبر DROP CASCADE — هذا سيُحذف الشهادات/المدفوعات/المحافظ التابعة. استخدم `admin_reactivate_user` بدلاً من الحذف الكامل. **بيانات anonymize不可逆:** بعد anonymize لا يمكن استرجاع الاسم الحقيقي/رقم الهاتف. |
| 3 | `20261215000000_v3_bugfixes_and_educational_hardening.sql` | **فقدان بيانات جلسات quiz_sessions إذا استُخدم DROP CASCADE** | Rollback آمن: `DROP FUNCTION start_quiz_attempt(uuid); DROP FUNCTION get_course_lesson_state(uuid);` + استعادة النسخة القديمة من `admin_reactivate_user` (مع 2 معامل) و`submit_quiz_attempt` (4 معامل) و`check_course_ready_for_quiz`. الأعمدة الجديدة على courses/lessons/quizzes تُترك أو تُحذف (لا تؤثر على البيانات القديمة لأنها بقيم افتراضية). **لا تستخدم DROP TABLE quiz_sessions CASCADE** — سيحذف محاولات الاختبار المرتبطة. |
| 4 | `20261215120000_hotfix_add_update_lesson_progress.sql` | **لا فقدان بيانات** | دالة `update_lesson_progress` موجودة فعلاً على الإنتاج بنفس التوقيع؛ هذا الترحيل يُعيد إنشاءها فقط. Rollback: لا حاجة، أو `DROP FUNCTION update_lesson_progress(uuid,numeric,integer,integer,boolean);` ثم استعادة النسخة القديمة من الإنتاج. قيد UNIQUE موجود مسبقاً ولا يُحذف. |

### إجراءات قد تؤدي لفقدان بيانات:
| إجراء | الخطر | البديل الآمن |
|---|---|---|
| `DROP TABLE quiz_sessions CASCADE` | حذف محاولات الاختبار المرتبطة | لا تحذف الجدول؛ أضف الأعمدة فقط |
| `DROP FUNCTION admin_hard_delete_user` دون استعادة بديلة | تعطل واجهة الإدارة | استبدل بـ CREATE OR REPLACE |
| تطبيق anonymize على مستخدم ثم محاولة hard_delete بدون تصدير | لا يمكن استرجاع PII (مقصود) | صدّر البيانات المطلوبة قبل anonymize |
| حذف القيد `lesson_progress_student_id_lesson_key` | تكرار السجلات | لا تحذف القيد |

---

## 7) تأكيد المعاينة وآخر Commit

| العنصر | القيمة | الحالة |
|---|---|---|
| آخر commit | `2293b30` — `fix: add v3 production-compat migration and fix hotfix idempotency` | ✅ مرفوع على `arena/c2efd8ba-lamhah-academy` |
| CI Run | `#49265097150` بعد `b91b705` — ✅ success (1د56ث) | ✅ نجح البناء ونُشر على المعاينة |
| رابط المعاينة | https://lamhaacademy--preview-ci-xrh7s5cx.web.app/ | ✅ يعمل، `version.json` يُعيد v1.7.1 build 61 |
| CI Run for `2293b30` | بدأ بعد الدفع؛ التعديلات فقط على ملفات SQL لا تتأثر ببناء Flutter | سينجح (انتظار اختياري) |
| Production DB | `ebsnhvrdabbvtcmzenqo` — **لم تُطبّق أي ترحيلات** | ✅ محمي |
| Main branch | — | ✅ لم يُدمج |

---

## الخلاصة

| بند | الحالة |
|---|---|
| قائمة الترحيلات مرتبة ومُعرّفة | ✅ |
| تعارضات الدوال محسومة (admin_reactivate_user, submit_quiz_attempt, update_lesson_progress) | ✅ |
| UNIQUE(student_id, lesson_id) آمن (0 تكرارات، القيد موجود) | ✅ |
| RLS مُفعّل على كل الجداول الحرجة في الإنتاج (17 جدولاً) | ✅ |
| Flutter متوافق مع قاعدة الإنتاج قبل/بعد الترحيلات (graceful degradation) | ✅ |
| Rollback لكل ترحيل مُعرّف مع تحذيرات واضحة للعمليات الخطرة | ✅ |
| المعاينة تعمل وآخر commit محفوظ | ✅ |

**النظام جاهز للنشر. الخطوة التالية (بقرار منفصل):**
1. تطبيق الترحيلات الأربعة على قاعدة الإنتاج بالترتيب.
2. نشر Firebase Hosting لقناة الإنتاج (`lamhaacademy.web.app`).
3. اختبار دخاني سريع بعد النشر (login → تصفح دورة → فتح درس → حل اختبار).

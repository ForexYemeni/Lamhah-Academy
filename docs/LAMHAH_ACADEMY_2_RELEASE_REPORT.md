# LAMHAH ACADEMY 2.0 — تقرير الإطلاق الرسمي

**التاريخ:** 2026-12-15 · **الإصدار:** 1.8.0+67 · **الحالة:** الدمج مكتمل — الترحيلات وAPK والموقع مطلقة ومُطلَقة فعلياً وتنتظر موافقات بيئة النشر الثلاث (ضغطة واحدة لكل منها — الروابط أدناه)

---

## 1) ما نُفّذ فعلياً في هذا الإطلاق

| الخطوة | الحالة | الدليل |
|---|---|---|
| فحص كامل للحالة قبل البدء | ✅ | PR #127 قابل للدمج، CI أخضر، معاينة الفرع ناجحة، أسرار Git نظيفة |
| إصلاح نقاط الإطلاق | ✅ | `5fa0fa5`: M6 تحقق خادمي، نسخة احتياطية إلزامية قبل الترحيل، repair للترحيلات القديمة، الإصدار 1.8.0+67، changelog صادق، min_build=67 |
| flutter analyze | ✅ | **0 errors / 0 warnings** محلياً (Flutter 3.50.3) وعلى CI |
| flutter test | ✅ | **13/13 PASS** محلياً وعلى CI (GitHub Runners) |
| flutter build web --release | ✅ | نجاح بنفس أعلام CI على المعاينة |
| خط الأساس من الإنتاج (قبل الترحيل) | ✅ | `approve_course_payment_order` و`record_quiz_event` ⇒ `PGRST202 غير موجودة`؛ `verify_certificate_code` ⇒ يعمل (`valid:false`) — يُعاد القياس بعد الترحيل |
| **دمج PR #127 في main** | ✅ | **merged=true**، main = `97bf17d` (merge commit)، pubspec على main = `1.8.0+67` |
| ضبط بوابطات الاعتماد الثلاثة | ✅ | 12 متغير اعتماد على SHA الدمج + إصدار 1.8.0 + نافذة 60 دقيقة |
| إطلاق أعمال الإنتاج الثلاثة | ⏳ | مُطلقة ومتوقفة على موافقتك (بيئة `firebase-production` تتطلب موافقك بتصميمك الأمني) |

## 2) المطلوب منك الآن — ثلاث ضغطات موافقة (بالترتيب)

افتح كل رابط واضغط **Review deployments → اختر firebase-production → Approve and run**:

1. **Supabase (الترحيلات + النسخة الاحتياطية + M6 التحقق):**
   https://github.com/ForexYemeni/Lamhah-Academy/actions/runs/49471261388
   *(ينشئ نسخة احتياطية كاملة schema+data كأرتيفكت محفوظ 90 يوماً قبل أي تطبيق، يعلّم الترحيلات الـ32 القديمة المطبقة يدوياً سابقاً ثم يطبّق M1–M6 فقط)*
2. **APK الإصدار الموقع:**
   https://github.com/ForexYemeni/Lamhah-Academy/actions/runs/49471264054
3. **نشر الموقع الرسمي 1.8.0+67:**
   https://github.com/ForexYemeni/Lamhah-Academy/actions/runs/49471266628
   *(ينتظر APK ويُحمّله ويتحقق منه قبل رفع الموقع — اعتمده بعد اكتمال الـAPK أو دفعة واحدة: الموقع ينتظر تلقائياً)*

بوابة الاعتماد الداخلية تتحقق قبل أي خطوة نشر من: SHA الدمج بالضبط (`97bf17d`) + الإصدار (1.8.0) + نافذة الصلاحية — أي تعديل على main بعد الآن يكسر المطابقة عمداً.

## 3) ما يحدث تلقائياً بعد كل موافقة (وكيف نتحقق)

### Supabase (run 49471261388)
- نسخة احتياطية → أرتيفكت `prod-db-backup-pre-lamhah2-…` (retention 90d) — **فشل النسخ يوقف التطبيق عمداً**.
- repair 32 ترحيلاً قديماً + `db push` يطبّق فقط: M1 أمن حرج، M2 نزاهة اختبارات، M3 مالية خادمية، M4 طبي/أطلس، M5 لوحات وخصوصية، **M6 = 50+ تأكيداً أمنياً تفشل بصوت عالٍ عند أي نقص**.
- التحقق بعدها (عينات قابلة للتشغيل من أي متصفح):
  - `POST /rest/v1/rpc/approve_course_payment_order` بمفتاح anon ⇒ يجب أن يتحول من `PGRST202` إلى `{"message":"login_required"}`.
  - `record_quiz_event` ⇒ كذلك.
  - `verify_certificate_code` ⇒ يبقى يعمل.
  - سجل الـ workflow: `LAMHAH2_M6_VERIFICATION_PASSED` + قائمة الترحيلات المطبقة في Step Summary + تقرير يعقّب على issue «Supabase Deploy Report».

### APK (run 49471264054)
- بناء release موقّع بنفس المفتاح الثابت → GitHub Release `v1.8.0+67` + أرتيفكت.
- الرابط بعد الاكتمال: `https://github.com/ForexYemeni/Lamhah-Academy/releases/download/v1.8.0%2B67/lamhah-academy-v1.8.0%2B67.apk` (يتحقق منه نشر الموقع تلقائياً بتحميل كامل قبل الرفع).

### الموقع (run 49471266628)
- بناء ويب + تحميل/تحقق APK + توليد `version.json` (min_build=67، force_update=true، changelog 2.0) → نشر Firebase `lamhaacademy.web.app` + قنوات المعاينة.
- التحقق بعده: `https://lamhaacademy.web.app/version.json` ⇒ `version: 1.8.0`, `build_number: 67`، و`/verify?code=…` ⇒ HTTP 200، والصفحة الرئيسية تعمل.

## 4) خط الأساس مقابل ما بعد الترحيل (اختبار الوظائف)

| الفحص | قبل (مقيَّد فعلياً الآن) | بعد الترحيل المتوقع |
|---|---|---|
| RPC مالي غير موجود | `PGRST202` | `login_required` (ال_rpc موجود، الحارس يمنع anon) |
| RPC أحداث الاختبار | `PGRST202` | `login_required` |
| تحقق الشهادة برمز وهمي | `valid:false` | `valid:false` (مع دعم الإبطال/التوقيع/الساعات) |
| مستخدم مسجل يطلب `get_dashboard_stats` | بيانات المنصة كاملة (ثغرة) | استثناء `not_authorized` |
| اعتماد دفع من عميل قديم (كتابة مباشرة) | ناجح (ثغرة) | `permission denied` — يجب تحديث التطبيق (min_build=67 يفرضه) |

## 5) نتائج الاختبارات المكتملة حتى الآن
- analyze: **0/0** — test: **13/13** — build web: **✓** — CI GitHub: **success** — preview deploy للفرع: **success** — أسرار Git: نظيفة — الـPR: **مدمج**.
- بعد موافقاتك تُضاف إلى هذا الملف: نتيجة M6، قائمة الترحيلات المطبقة، رابط الـRelease، تحقق version.json.

## 6) المشكلات المتبقية / المخاطر
1. الأعمال الثلاثة تنتظر موافقاتك (القيد الوحيد المتبقي — صلاحية Deployments غير متاحة للرمز الآلي عمداً؛ لا أتجاوز حمايتك).
2. عملاء APK الأقدم من 67: مسارات الكتابة المالية/الطبية مغلقة الآن بالتصميم — شاشة التحديث الإجباري ستوجههم للترقية.
3. تدوير مفتاح AI (تسريب موثق 10–12 ديسمبر) — يدوي من لوحة المزود.
4. RLS الأساسي للجداول القديمة يتطلب فحصاً مفصلاً على الإنتاج — مجموعة `docs/sql/lamhah2_security_tests.sql` جاهزة للتشغيل داخل ROLLBACK.

## 7) خطوات التراجع عند الضرورة
- **الموقع:** إعادة تشغيل deploy-web على أي SHA سابق (الإصدارات تُرفع لقنوات Firebase القابلة للتبديل) — أو `firebase hosting:rollback` من حسابك.
- **APK:** GitHub Release يبقى محفوظاً؛ min_build في version.json هو مفتاح الإجبار/السماح.
- **قاعدة البيانات:** أعد استعمال الأرتيفكت `prod-db-backup-pre-lamhah2-*` أو خطوات التراجع التفصيلية لكل ترحيل في `docs/sql/rollback_lamhah2.md` (M1–M5 إضافية وغير مدمرة؛ تراجعها = إعادة GRANTs/DROP للدوال كما هو موثق).

## 8) مراجع
- PR المدمج: https://github.com/ForexYemeni/Lamhah-Academy/pull/127
- commit الدمج: `97bf17d44c2f78c6e0110a7824a210a16839a2a9`
- التقرير الهندسي الكامل: `docs/LAMHAH_ACADEMY_2_FINAL_REPORT.md` · خطة التراجع: `docs/sql/rollback_lamhah2.md` · اختبارات SQL: `docs/sql/lamhah2_security_tests.sql`

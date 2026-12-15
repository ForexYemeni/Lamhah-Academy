# خطة التراجع — Lamhah Academy 2.0 (Migrations M1–M5)

كل ترحيلات الفرع `feat/lamhah-academy-2` **إضافية وغير مدمرة**: لا تحذف أعمدة
بيانات ولا جداول ولا صفوف. ما تفعله فقط: إنشاء أعمدة/جداول/دوال/سياسات جديدة،
تغيير GRANTs/REVOKEs، واستبدال تعريفات دوال RPC. لذلك التراجع ممكن بالكامل.

## قاعدة ذهبية
التطبيق القديم (إصدارات < 1.8.0) **سيتوقف عن تسليم الاختبارات** بعد M2
(by design — التصميم القديم كان ثغرة تجاوز). تراجع M2 يعيد الحالة السابقة
مع بقاء بيانات الاختبارات سليمة.

## M1 — 20261216000000 (أدوار، إحصاءات، AI، مجتمع، audit، شهادات)
```sql
-- 1) إعادة فتح الإحصاءات (يعيد الثغرة — لا تفعل إلا بعد فهم السبب)
CREATE OR REPLACE FUNCTION public.get_dashboard_stats() ...  -- النسخة القديمة من git history
-- 2) إعادة سياسة الاشتراكات الذاتية (يعيد الثغرة)
DROP POLICY IF EXISTS ai_subs_insert_own ON public.ai_subscriptions;
CREATE POLICY ai_subs_insert_own ON public.ai_subscriptions
  FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
-- 3) سياسة المجتمع: أعدها للسلوك القديم أو احذفها
DROP POLICY IF EXISTS community_member_self_join ON public.community_memberships;
-- 4) write_audit: أعد النسخة السابقة (من ملف 20261211100000)
-- 5) staff_roles: أعد منح DML
GRANT INSERT, UPDATE, DELETE ON public.staff_roles TO authenticated;
-- 6) الشهادات: الأعمدة تبقى (آمنة)، وأعد دالة التحقق القديمة إن أردت سلوك "دائماً valid"
```

## M2 — 20261216010000 (نزاهة الاختبارات)
```sql
-- الأعمدة/الجداول الجديدة تبقى (آمنة). التراجع عن السلوك:
-- أ) إعادة السماح بالتسليم بلا جلسة (لا يُنصح به):
--    عدّل بداية submit_quiz_attempt: اجعل p_session_id NULL مسموحاً.
-- ب) إعادة دالة التسليم القديمة من git (تتجاوز كل الضوابط — يعيد الثغرة).
GRANT INSERT, UPDATE, DELETE ON public.quiz_attempts TO authenticated; -- إن رجعت للكتابة العميلة
```

## M3 — 20261216020000 (المالية)
```sql
-- إعادة كتابة العميل المباشر (يعيد الثغرة المالية — خطير):
GRANT UPDATE, DELETE ON public.payment_orders TO authenticated;
GRANT UPDATE, DELETE ON public.payout_requests TO authenticated;
GRANT UPDATE, DELETE ON public.library_purchases TO authenticated;
DROP FUNCTION IF EXISTS public.approve_course_payment_order(uuid,text);
DROP FUNCTION IF EXISTS public.reject_payment_order(uuid,text);
DROP FUNCTION IF EXISTS public.process_library_purchase(uuid,text,text);
DROP FUNCTION IF EXISTS public.process_payout_request(uuid,text,text);
-- سياسات الإيصالات: احذف بالاسم إن أردت
DROP POLICY IF EXISTS lamhah2_receipts_select_receipts ON storage.objects;
DROP POLICY IF EXISTS lamhah2_receipts_insert_receipts ON storage.objects;
DROP POLICY IF EXISTS lamhah2_receipts_select_payment-receipts ON storage.objects;
DROP POLICY IF EXISTS lamhah2_receipts_insert_payment-receipts ON storage.objects;
-- بيانات مالية موجودة لم تُلمس إطلاقاً في M3 (لا حاجة لتراجع بيانات).
```

## M4 — 20261216030000 (الطبي/الأطلس)
```sql
-- إعادة الإجابات إلى الأعمدة العامة (يعيد تسريب الإجابات):
UPDATE public.atlas_quiz_questions q
   SET correct_index = k.correct_index
  FROM private.atlas_answer_keys k WHERE k.question_id = q.id;
DROP TRIGGER IF EXISTS trg_atlas_strip_answers ON public.atlas_quiz_questions;
ALTER TABLE public.atlas_quiz_questions ALTER COLUMN correct_index SET NOT NULL;
GRANT INSERT, UPDATE, DELETE ON public.atlas_quiz_questions TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.atlas_quiz_attempts TO authenticated;
GRANT INSERT, UPDATE ON public.medical_case_attempts TO authenticated;
DROP TRIGGER IF EXISTS trg_medical_strip_answers ON public.medical_cases;
DROP FUNCTION IF EXISTS public.submit_medical_case_quiz(uuid,jsonb);
DROP FUNCTION IF EXISTS public.submit_atlas_quiz(uuid,jsonb);
-- المحتوى العام بقي نظيفاً (تمت إزالة مفاتيح الإجابات من questions jsonb) —
-- لاستعادة الأجاب داخل jsonb القديم: docs/sql لديها سجل النسخ في private tables.
```

## M5 — 20261216040000 (لوحات + خصوصية المحتوى)
```sql
-- RPCات الإحصاءات: DROP فقط (العميل يعود للحساب المحلي تلقائياً عبر الـ fallback)
DROP FUNCTION IF EXISTS public.get_student_dashboard_stats();
DROP FUNCTION IF EXISTS public.get_instructor_dashboard_stats();
DROP FUNCTION IF EXISTS public.get_admin_dashboard_stats();
DROP FUNCTION IF EXISTS public.get_course_content_bundle(uuid);
DROP FUNCTION IF EXISTS public.get_lesson_content(uuid);
DROP FUNCTION IF EXISTS public.get_course_lesson_counts(uuid[]);
-- الكود العميل يحتوي fallbacks تلقائية لكل مسار → لا انقطاع خدمة.
```

## ترتيب التراجع الموصى به
M5 ← M4 ← M3 ← M2 ← M1 (العكس الزمني)، مع إعادة تشغيل
`docs/sql/lamhah2_security_tests.sql` بعد كل خطوة لتأكيد الحالة.

# دليل النسخ الاحتياطي الكامل ونقل «أكاديمية لمحة» إلى GitHub و Supabase جديدين

يحتوي هذا الدليل على الخطوات العملية الدقيقة لنسخ **المشروع كاملاً (الكود + قاعدة البيانات + الدورات والـ 50 محاضرة + الاختبارات + التقدم + الإعدادات)** ونقله إلى **مستودع GitHub جديد** و**مشروع Supabase جديد** خلال دقائق.

---

## أولاً: أخذ نسخة احتياطية كاملة من قاعدة Supabase الحالية (`ebsnhvrdabbvtcmzenqo`)

### الطريقة الأولى (الأسرع والأشمل — عبر السكربت الجاهز `backups/supabase_backup_restore.sh`):
1. افتح لوحة تحكم **Supabase** لمشروعك الحالي ← **Project Settings** ← **Database** ← انسخ **Connection String (URI)**.
2. شغّل الأمر التالي من جهازك:
```bash
bash backups/supabase_backup_restore.sh backup "postgresql://postgres:YOUR_DB_PASSWORD@db.ebsnhvrdabbvtcmzenqo.supabase.co:5432/postgres"
```
سينتج لك ملف مضغوط كامل `backups/snapshot_YYYYMMDD_HHMMSS.tar.gz` يحتوي على:
- **`01_schema.sql`**: جميع الجداول، الدوال البرمجية (`RPCs`)، الـ `Triggers`، وسياسات الحماية (`RLS`).
- **`02_data.sql`**: جميع البيانات (الدورات، الوحدات، الـ 50 محاضرة التمريضية، الـ 50 سؤالاً ومفاتيح الإجابة في `private.quiz_answer_keys`، تقدم الطلاب، الشهادات، الأطلس، الحالات، وإعدادات المنصة).

> **تنبيه أمني مهم:** لا ترفع ملف `02_data.sql` إلى مستودع GitHub **عام (Public)** إذا كان يحتوي على بيانات حقيقية للطلاب أو مفاتيح API؛ احفظه دائماً في مستودع **خاص (Private)** أو في جهازك/Google Drive.

---

## ثانياً: رفع المشروع إلى مستودع GitHub جديد

1. أنشئ مستودعاً جديداً (يُفضل **Private**) على GitHub، مثلاً: `https://github.com/YOUR_USER/NEW-REPO.git`.
2. من داخل مجلد المشروع على جهازك، نفّذ الأوامر التالية:
```bash
git remote add new-origin https://github.com/YOUR_USER/NEW-REPO.git
git push new-origin main
```
وبهذا ينتقل **كود الموقع (Flutter Web) + تطبيق Android Lite + جميع ملفات `supabase/migrations` + الـ `Edge Functions` + ملفات CI/CD** بالكامل للمستودع الجديد!

---

## ثالثاً: ربط المشروع بقاعدة بيانات Supabase جديدة

1. أنشئ مشروعاً جديداً على [supabase.com](https://supabase.com) وانسخ منه 3 قيم:
   - **`Project URL`** (مثلاً: `https://NEW_REF.supabase.co`)
   - **`anon public key`**
   - **`Database Connection String (URI)`**
2. استعِد النسخة الاحتياطية إلى القاعدة الجديدة بأمر واحد:
```bash
bash backups/supabase_backup_restore.sh restore "postgresql://postgres:NEW_DB_PASSWORD@db.NEW_REF.supabase.co:5432/postgres" ./backups/snapshot_YYYYMMDD_HHMMSS
```
3. حدّث رابط المشروع ومفتاح `anon` الجديدين في ملفين داخل الكود:
   - **`lib/core/app_core.dart`** (`supabaseUrl` و `supabaseKey`).
   - **`android-lite/app/src/main/java/com/lamhah/academy/lite/MainActivity.kt`** (إذا تغيّر رابط Supabase أو الموقع).
4. ارفع الـ Edge Functions (مثل `send-push-notification`) للمشروع الجديد عبر Supabase CLI:
```bash
supabase link --project-ref NEW_REF
supabase functions deploy send-push-notification
supabase secrets set FIREBASE_SERVICE_ACCOUNT_B64="YOUR_BASE64_JSON"
```
5. أضف الـ Secrets المطلوبة في مستودع GitHub الجديد (**Settings → Secrets and variables → Actions**):
   - **`FIREBASE_SERVICE_ACCOUNT`** (لنشر الويب على Firebase Hosting).
   - **`ANDROID_KEYSTORE_BASE64`**, **`KEYSTORE_PASSWORD`**, **`KEY_ALIAS`**, **`KEY_PASSWORD`** (لتوقيع تطبيق Android Lite).

6. ادفع التعديلات إلى `main` وسيعمل النشر التلقائي فوراً على المشروع الجديد 100%!

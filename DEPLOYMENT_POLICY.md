# سياسة النشر — أكاديمية لمحة
# Deployment Policy — Lamhah Academy

**آخر تحديث / Last updated:** 2026-12-14

---

## 🎯 المبادئ / Principles

1. **الإنتاج (Production) محمي.** لا يتم نشر أي كود جديد على الموقع المباشر (`https://lamhaacademy.web.app/`) إلا بعد موافقة صريحة من المالك لكل إصدار.
2. **المعاينة (Preview) تلقائية.** كل دفع (push) لأي فرع غير `main` يُبني ويُنشر تلقائياً على قناة معاينة في Firebase Hosting لاختباره قبل الدمج.
3. **البُنى الفاشلة لا تُنشر أبداً.** فشل `flutter build web` أو فشل التحقق يُوقف النشر فوراً.
4. **لا موافقة مسبقة دائمة.** كل إصدار إنتاج يحتاج موافقة منفصلة؛ موافقة اليوم لا تعني موافقة الغد.

---

## 🚦 بيئات النشر / Environments

| البيئة / Environment | الرابط / URL | طريقة التفعيل / Trigger | موافقة مطلوبة / Approval |
|---|---|---|---|
| **Preview** | `https://lamhah-academy-c6c78.web.app/preview-ci/...` | أي push لفرع غير `main` | ❌ تلقائي |
| **Production** | `https://lamhaacademy.web.app/` | `workflow_run` بعد نجاح APK من `main`؛ أو `workflow_dispatch` باختيار `production` | ✅ إلزامية عبر GitHub Environment `firebase-production` |

---

## 🔄 سير العمل / Workflow

### المعاينة التلقائية (Automatic Preview)
1. المطوّر يدفع إلى فرع الميزات (مثل `arena/...`, `preview/...`).
2. GitHub Actions يُشغّل سير عمل `Build and Deploy Lamhah Academy (Web)` تلقائياً.
3. يبني Flutter Web، يتحقق من الملفات، ثم ينشر على قناة `preview-ci` في Firebase Hosting.
4. رابط المعاينة يظهر في ملخص الـ run.
5. انتهاء الصلاحية: 30 يوماً، ثم يُحذف تلقائياً.

### النشر للإنتاج (Production Release)
1. يتم دمج الفرع إلى `main`.
2. سير عمل `Build Lamhah Academy APK` يُبني ملف APK ويرفعه إلى GitHub Releases.
3. عند نجاحه، يُشغّل سير عمل الـ Web تلقائياً — لكنه **يتوقف** عند بيئة `firebase-production` بانتظار الموافقة.
4. يصل إشعار للمراجعين المعتمدين في GitHub للضغط على "Review pending deployments".
5. بعد الموافقة: يُبنى Flutter Web، يُنشر على Firebase Hosting للموقع المباشر، ثم يُحدَّث GitHub Pages.
6. خطوة تحقق POST-deploy تتأكد من أن `version.json` و`index.html` والملف الرئيسي `main.dart.js` كلها تُحمَّل بصحيح.

### النشر اليدوي (Manual Dispatch)
- يمكن تشغيل السير عمل يدوياً من تبويب Actions باختيار:
  - `auto` (تلقائي بحسب الفرع)
  - `preview` (معاينة إجبارية)
  - `production` (إنتاج — يتطلب موافقة حتى لو شُغِّل من فرع غير main)

---

## 🛡️ الحماية / Protection Rules

- **بيئة `firebase-production`:** يجب أن تُهيَّأ في إعدادات المستودع:
  - `Settings > Environments > firebase-production > Required reviewers`
  - إضافة المالك فقط كمراجع معتمد.
- **لا يمكن لأي Workflow تجاوز** هذا الحاجز — حتى `workflow_dispatch` يخضع له.
- **Secrets محمية:** `FIREBASE_SERVICE_ACCOUNT` لا يُعرض في اللوقات، ويُحذف من الـ runner بعد كل run.
- **Backups:** أخذ نُسخ احتياطية من `.github/workflows/deploy-web.yml` قبل التعديلات (موجودة في `.backups/`).

---

## 🧪 الاختبارات المطلوبة قبل الموافقة على الإنتاج

قبل الموافقة على أي نشر للإنتاج، يجب التحقق من:
- [ ] بناء Flutter Web ينجح بدون أخطاء
- [ ] تسجيل الدخول والخروج
- [ ] استعادة كلمة المرور
- [ ] تحميل الملف الشخصي
- [ ] لوحات تحكم الطالب / المدرّس / المشرف
- [ ] إدارة المستخدمين (عرض المؤرشفين، إعادة التفعيل)
- [ ] الدورات / التسجيل / المدفوعات محمية
- [ | صلاحيات الأدوار (لا يصل طالب أو مدرّس لصفحات المشرف)
- [ | اتصال Supabase يعمل بدون أخطاء في الـ console

---

## 🔙 الرجوع / Rollback

- للتراجع عن نشر إنتاج:
  1. اذهب إلى Firebase Hosting console > Release history.
  2. اختر الإصدار السابق واضغط "Rollback".
  3. أو شغِّل الـ workflow يدوياً من الـ commit الذي تريد إعادة نشره.

---

## 📞 المسؤولية / Ownership

- **النشر للإنتاج:** صاحب المشروع فقط (عبر الموافقة على Environment في GitHub).
- **نشر المعاينات:** تلقائي لكل المطوّرين على الفروع.
- **الـ CI/CD workflow:** `.github/workflows/deploy-web.yml`.

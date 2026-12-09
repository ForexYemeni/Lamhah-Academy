# أكاديمية لمحة | Lamhah Academy

مشروع Flutter تأسيسي بواجهة عربية RTL وألوان أزرق ملكي وأبيض ولمسات ذهبية.

## النشر السحابي إلى GitHub Pages
1. ارفع جميع ملفات المشروع إلى الفرع `main` في المستودع.
2. افتح Settings > Pages وتأكد أن Source مضبوط على GitHub Actions.
3. افتح Actions وشغّل `Build and Deploy Lamhah Academy` إذا لم يبدأ تلقائياً.
4. بعد نجاح التشغيل سيكون رابط الويب:
   https://forexyemeni.github.io/Lamhah-Academy/

## الربط مع AppCreator24
بعد نجاح نشر الويب، أضف داخل محرر AppCreator24 قسماً من نوع URL/Webpage، وضع الرابط أعلاه. لا تضع الرابط قبل نجاح النشر.

## Supabase
الواجهة الحالية لا تستخدم قاعدة البيانات بعد، رغم وجود اعتماد الحزمة. عند إضافة الاتصال نمرر SUPABASE_URL و SUPABASE_PUBLISHABLE_KEY وقت البناء. لا تضع service_role أو Secret key داخل تطبيق Flutter أو الويب.

## بناء ملف APK (أندرويد)
لا حاجة لتثبيت Flutter أو Android SDK على جهازك؛ يُبنى الـ APK تلقائياً في السحابة عبر GitHub Actions.

1. افتح تبويب **Actions** في المستودع وشغّل سير العمل `Build Lamhah Academy APK` (يدوياً عبر `workflow_dispatch`)، أو ادفع إلى الفرع `main`.
2. عند نجاح التشغيل، حمّل الأثر (Artifact) باسم `lamhah-academy-apk` من صفحة التشغيل؛ سيحتوي على `app-release.apk`.
3. ثبّت الملف على جهاز أندرويد (فعّل «المصادر غير معروفة» إن لزم). الملف موقّع تلقائياً بمفتاح تصحيح (debug) ويصلح للتثبيت المباشر، أمّا النشر على متجر Play فيتطلب مفتاح توقيع خاص بك لاحقاً.

ملاحظات تقنية:
- منصة Android تُولَّد أثناء البناء عبر `flutter create --platforms=android .`، ويُضاف إذن `INTERNET` واسم التطبيق العربي تلقائياً.
- بيانات الاتصال بـ Supabase (URL والمفتاح العام publishable فقط) تُمرَّر وقت البناء عبر `--dart-define`، ولا يُستخدم مفتاح `service_role`/`secret` داخل التطبيق أبداً.

## الحالة
واجهة تأسيسية؛ المصادقة وإدارة الدورات والاختبارات والشهادات والمدفوعات **موجودة في قاعدة البيانات** (19 جدولاً مُنشأً)، لكن كود Flutter الحالي لا يستخدم بعد جداول `quizzes`/`certificates` ودالة `admin_release_instructor_earnings`. بناء الويب والـ APK مُؤتمتان عبر GitHub Actions. هذا المستودع لا يُعدّل تلقائياً من هذه الحزمة؛ يجب رفع الملفات إليه أولاً.

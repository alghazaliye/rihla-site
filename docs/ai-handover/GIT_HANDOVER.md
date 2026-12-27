# GIT_HANDOVER.md

## معلومات المستودع
- **المسار**: `C:\xampp\htdocs\rihla-site`
- **الفرع الحالي**: `main`
- **الريموت**: `origin` → `https://github.com/alghazaliye/rihla-site.git`
- **حالة الفرع**: متزامن مع `origin/main` (لا Commits محلية غير مدفوعة).

## حالة العمل (تم الفحص بتاريخ 2026-12-14)
- **التغييرات غير المحفوظة**: لا يوجد (Working tree clean).
- **الملفات غير المتتبعة**: `docs/ai-handover/` فقط (نظام الذاكرة، لم يُضف إلى Git بعد).
- **Stash**: فارغ (لا توجد Stashes معلقة).
- **ملاحظة**: `config/config.php` مستثنى عبر `.gitignore` (يحتوي أسرار) — لا ترفعه.

## آخر العمليات (Git History)
1. `1bd587f` - Merge branch 'feature/seat-layout-render'
2. `a52ef03` - feat: استبدال تطبيق Android بالنسخة الأصلية الجديدة وتحديث التوثيق والملفات الأساسية
3. `91466e5` - Add native Android app under mobile/android-native
4. `634bf72` - Add OTP multi-provider Gmail SMTP, password reset flow, and CSS compatibility fallbacks
5. `4f44509` - Fix trip workflow logic, reorder action buttons, and enhance dark mode colors for trip management

## التوصيات للنموذج التالي
- لا تقم بـ `git add .` عشوائي.
- تحقق دائماً من `git status` قبل البدء.
- لا تدمج فروعاً دون موافقة المستخدم.

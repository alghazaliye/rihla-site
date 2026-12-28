# GITHUB_LOCAL_SYNC_VERIFICATION_AR — تدقيق مزامنة المستودع مع GitHub

**تاريخ التقرير:** 2026-12-28
**نوع التقرير:** فحص وتحقق **قراءة فقط** (لم تُنفَّذ أي عملية pull/merge/rebase/reset/clean، ولم يُغيَّر أي فرع).
**الغرض:** التحقق الفعلي مما إذا كانت آخر تحديثات GitHub قد جُلبت ودُمجت في المشروع المحلي.

---

## 1. المستودع والفرع الافتراضي

| البند | القيمة |
|---|---|
| المسار المحلي | `C:/xampp/htdocs/rihla-site` |
| المستودع البعيد (`origin`) | `https://github.com/alghazaliye/rihla-site.git` |
| الفرع الافتراضي على GitHub | **`main`** (`refs/remotes/origin/HEAD -> origin/main`) |
| الفروع الموجودة فعليًا على GitHub | **`main` فقط** (`git ls-remote --heads origin` برجع مرجعًا واحدًا: `refs/heads/main`) |

> ملاحظة مهمة: كل الفروع المحلية الأخرى (`feature/flutter-official-app`, `feature/cms-modernization`, `_backup/pre-sync-20261228`, `feature/hayya-nsaffer-brand`) **غير موجودة على GitHub إطلاقًا**، عدا `main`.

## 2. الفرع المحلي الحالي

| البند | القيمة |
|---|---|
| الفرع الحالي | `feature/flutter-official-app` |
| التتبّع (upstream) | **لا يوجد** (فرع محلي بالكامل، غير مدفوع) |
| حالة الشجرة | `git status` = **working tree clean** (لا تعديلات غير محفوظة، لا ملفات غير متتبَّعة) |

## 3. أحدث Commit على GitHub

| البند | القيمة |
|---|---|
| المراجع | `origin/main` |
| الـ Commit | `5b94f53` — `build(android): configure release keystore signing` |
| المؤلف/التاريخ | alghazaliye — 2026-12-27 21:57:09 +0000 |

## 4. أحدث Commit محلي

| الفرع | Commit | العنوان | التاريخ |
|---|---|---|---|
| `main` | `e12293b` | Merge origin/main (Google Studio updates) into main | 2026-12-28 00:14:40 +0300 |
| `feature/flutter-official-app` | `97f5a7d` | docs(flutter): record phase B migration status and gaps | 2026-12-28 00:56:40 +0300 |

## 5. حالة المقارنة بينهما

المقارنة عبر `git rev-list --left-right --count <فرع>...origin/main` (يسار = حصريّ للفرع، يمين = حصريّ لـ origin/main):

| الفرع | متقدّم عن origin/main | متأخّر عن origin/main | الحكم |
|---|---|---|---|
| `main` | 0 | **1** | متأخّر بلا أي Commit محلي فريد |
| `feature/flutter-official-app` | **5** | **1** | متقدّم بعمل محلي + متأخّر بتحديث بعيد |

- **merge-base** بين `feature/flutter-official-app` و`origin/main` = `e12293b` (نفس نقطة أساس `main` المحلي).
- **الاستنتاج:** `origin/main` تقدّم بـ Commit واحد (`5b94f53`) غير موجود لا في `main` المحلي ولا في فرع Flutter. والمقارنة تُظهر `0 1` لـ `main` أي أنه **سَلَف (ancestor) صرف** لـ origin/main ⇒ المزامنة ممكنة بـ Fast-forward نظيف.

## 6. عدد التحديثات البعيدة غير الموجودة محليًا

**= 1 Commit** فقط:

| Commit | العنوان | الملفات المتأثرة |
|---|---|---|
| `5b94f53` | build(android): configure release keystore signing | `flutter_app/android/app/build.gradle` (تعديل)، `flutter_app/android/key.properties.example` (جديد) |

الدليل: `git log --oneline main..origin/main` أعاد سطرًا واحدًا فقط، و`git diff --stat main origin/main` أعاد هذين الملفين فقط (39 إضافة، 2 حذف).

> محتوى `key.properties.example` = **قيم بديلة فقط (placeholders)** ولا يحوي أي سرّ حقيقي — آمن، لكن ما زال غير موجود محليًا.

## 7. عدد التحديثات المحلية غير الموجودة على GitHub

**= 5 Commits**، كلها على `feature/flutter-official-app` (فرع غير مدفوع):

| Commit | الرسالة |
|---|---|
| `6d08be3` | feat(flutter): interpret published Visual Builder layouts |
| `09c097a` | test(flutter): replace placeholder with real layout and booking tests |
| `680d923` | feat(flutter): share booking and ticket text |
| `3bf5130` | test(db): add guarded staging harness for migration 22 |
| `97f5a7d` | docs(flutter): record phase B migration status and gaps |

- `main` المحلي: **0 Commit فريد** (لا شيء غير مدفوع عليه).
- الفروع `feature/cms-modernization` (0 متقدّم/20 متأخّر)، `_backup/pre-sync-20261228` (0/11)، `feature/hayya-nsaffer-brand` (0/24): **كلها متأخّرة فقط**، أي أن أعمالها موجودة أصلًا داخل تاريخ `origin/main` ولا تحوي Commits فريدة غير مدفوعة.
- يوجد أيضًا **stash** واحد: `stash@{0}: On feature/cms-modernization: WIP: cms local changes before main pull (duplicatePage etc.)` (تغييرات غير مُلتزَمة محفوظة، ليست Commit).

## 8. هل تم الدمج فعلًا؟

**لا.**

- آخر تحديث على GitHub (`5b94f53`) **لم يُدمج** في `main` المحلي ولا في الفرع الحالي.
- التحديثات المحلية الخمسة (عمل المرحلة B على Flutter) **لم تُرفع** إلى GitHub.
- لا يوجد أي Merge Commit يجسر `5b94f53` في التاريخ المحلي (merge-base لا يزال `e12293b`).

## 9. التعارضات والتعديلات المحلية غير المحفوظة

| البند | الحالة |
|---|---|
| تعديلات غير محفوظة في الشجرة | ❌ لا يوجد (`working tree clean`) |
| ملفات غير متتبَّعة | ❌ لا يوجد |
| تعارضات دمج | ❌ لا يوجد أي دمج جارٍ |
| الـ stash | ⚠️ يوجد stash واحد على `feature/cms-modernization` (WIP قديم) |

## 10. أهم الملفات والتحديثات التي تم التحقق منها

تحقق بالمقارنة الفعلية للشجرة (`git diff --name-status origin/main HEAD`) وسلامة التاريخ:

**أ. تعديلات منجزة وموجودة محليًا وصحيحة:**
- `admin/design.php`, `includes/DesignTokenService.php`, `assets/js/admin-design.js`, `assets/css/admin-design.css`, `database/migrations/20261228_22_design_center.sql`, `tools/_design_center_selftest.php` ⇒ **Design Center موجود** (Commit `3b21fba` مؤكَّد أنه سلف لـ `main` المحلي عبر `git merge-base --is-ancestor`).
- `api/v1/index.php` ⇒ **لا يختلف** بين الفرع المحلي و`origin/main` (متزامن).
- ملفات الترحيلات لم تتعارض؛ وأُضيف محليًا `tests/migration_22_staging_test.php` (اختبار Staging محمي).
- ملفات Flutter الجديدة موجودة في الفرع الحالي: `lib/domain/models/visual_layout_models.dart`, `lib/presentation/widgets/visual_layout_section.dart`, `lib/core/utils/share_utils.dart`, واختبارات `test/unit/*`, `test/widget/*`, `integration_test/visual_builder_live_test.dart` (35 ملفًا تحت `flutter_app/lib`).
- توثيق المرحلة B موجود: `docs/flutter-migration/*` (11 ملفًا) + `docs/system-audit/POST_SYNC_INTEGRATION_AUDIT_AR.md`.

**ب. ملفات موجودة على GitHub وليست في الفرع الحالي:**
- `flutter_app/android/key.properties.example` + تعديل `flutter_app/android/app/build.gradle` (من `5b94f53` — غير موجود محليًا).
- `flutter_app/integration_test/booking_flow_test.dart` ⇒ موجود على `origin/main` لكن **حُذف عمدًا** محليًا (كان اختبارًا نائبًا `expect(true, isTrue)` واستُبدل باختبارات حقيقية).

## 11. النتيجة النهائية والتوصية

### النتيجة: **غير متزامن**

لأن هناك تحديثًا على GitHub **لم يصل** إلى المشروع المحلي:

> Commit `5b94f53` (إعداد توقيع الإصدار) على `origin/main` غير موجود في `main` المحلي ولا في فرع Flutter، إضافةً إلى 5 Commits محلية على `feature/flutter-official-app` لم تُرفع.

المشروع **قريب جدًا** من التزامن (فرق Commit واحد فقط)، لكن التزامن **لم يكتمل**.

### خطة المزامنة الآمنة المقترحة (بانتظار موافقتك — لم يُنفَّذ منها شيء)

1. **حفظ أمان أولًا:** لا حاجة لتغييرات؛ الشجرة نظيفة.
2. **مزامنة `main` المحلي (Fast-forward فقط):**
   `git switch main` ثم `git merge --ff-only origin/main` (0 متقدّم/1 متأخّر ⇒ سينجح بلا تعارض، ودون Merge Commit).
3. **إعادة تأسيس فرع Flutter على آخر main** (اختياري وأفضل قبل الرفع):
   إما `git switch feature/flutter-official-app` ثم `git rebase main`، أو الدمج `git merge main`.
   - المتوقّع: لا تعارضات، لأن `5b94f53` يمسّ `flutter_app/android/*` فقط ولا يتقاطع مع ملفاتنا المتغيّرة.
4. **دفع الفرع:** `git push -u origin feature/flutter-official-app` — **لو أردت نشره للنقاش** (لا يمسّ `main`).
5. **قرار منفصل:** هل ندمج فرع Flutter في `main`؟ هذا يتطلّب موافقتك الصريحة (ممنوع حاليًا وفق تعليماتك).

### تحذيرات
- `5b94f53` يعدّل **توقيع إصدار Android** — يُفضَّل مراجعته قبل أي دمج، وتأكيد أن لا `key.properties`/`.jks` حقيقي داخله (الموجود مثال فقط).
- حذف `booking_flow_test.dart` **مقصود** (اختبار نائب)؛ عند الدمج سيظهر كحذف مشروع.

### الأدلة (أوامر Git المُنفَّذة فعليًّا)
`git remote -v` • `git fetch origin --prune --tags` • `git branch -vv` • `git branch -r -vv` • `git ls-remote --heads origin` • `git rev-list --left-right --count <branch>...origin/main` • `git merge-base` • `git log --oneline main..origin/main` • `git show --stat 5b94f53` • `git diff --stat main origin/main` • `git diff --name-status origin/main HEAD` • `git stash list`

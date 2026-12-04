-- نفّذ هذه الترقية مرة واحدة لإتاحة إضافة أسماء المدن بلغات متعددة.
-- يبقى العمود name_ar مرجعاً أساسياً (الاسم العربي) للتوافق مع البحث والمسارات القائمة،
-- وتُخزَّن الأسماء بلغات أخرى بصيغة {"en":"Sanaa"} داخل translations_json.
ALTER TABLE cities ADD COLUMN IF NOT EXISTS translations_json JSON NULL AFTER name_ar;

-- ترحيل دعم اللغتين (عربي/إنجليزي) في جداول CMS
-- يضيف عمود title_en إلى cms_pages و cms_sections
-- قابل للتكرار (Idempotent) عبر التحقق قبل الإضافة

ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL AFTER title_ar;
ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL AFTER title_ar;

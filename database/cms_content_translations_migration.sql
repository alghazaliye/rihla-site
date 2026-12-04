-- Flexible per-language content and SEO fields for CMS pages and sections.
-- Safe to rerun; legacy title_ar/title_en and SEO columns remain unchanged.
SET NAMES utf8mb4;
ALTER TABLE cms_pages
ADD COLUMN IF NOT EXISTS translations_json JSON NULL;
ALTER TABLE cms_sections
ADD COLUMN IF NOT EXISTS translations_json JSON NULL;
ALTER TABLE cms_pages
ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL;
ALTER TABLE cms_sections
ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL;

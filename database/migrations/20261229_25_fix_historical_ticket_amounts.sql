-- =====================================================================
-- المرحلة 25 — تصحيح بيانات تاريخية: تكرار قيمة التذاكر على مستوى الحجز
-- التاريخ: 2026-12-29
-- المرجع : FIN-TKT-02 (تدقيق واستكمال النظام المالي)
--
-- المشكلة (قراءة فقط 2026-12-29 على قاعدة التشغيل rihla):
--   الحجز 68 (BK-2026-626678) والحجز 69 (BK-2026-080218) إجمالي كلٍّ منهما 100000.00،
--   ولكل حجز تذكرتان بقيمة 100000.00 لكل تذكرة => مجموعهما 200000.00 أي ضعف الإجمالي.
--   السبب: نسخة قديمة من إصدار التذاكر كانت تنسخ قيمة الإجمالي لكل تذكرة بلا توزيع.
--
-- الدلالة المعتمدة (مثبَّتة في الكود الحالي):
--   tickets.amount = حصة التذكرة من bookings.total_amount، ومجموع التذاكر = الإجمالي تمامًا.
--   المرجع: BookingService::issueTickets و sp_booking_issue_tickets
--   (share = ROUND(total/count, 2)، والتذكرة الأخيرة تستوعب فرق التقريب).
--
-- نطاق التصحيح:
--   لكل حجز لديه تذاكر ومجموع قيمها <> إجمالي الحجز => إعادة توزيع القيمة على تذاكره
--   مرتّبةً حسب id، دون حذف أي صف ودون المساس بـ bookings.total_amount.
--   (الحجوزات بلا تذاكر لا تُمسّ — لا تُنشأ تذاكر جديدة في هذا الترحيل.)
--
-- مبادئ السلامة:
--   - لا حذف بيانات: UPDATE على tickets.amount فقط.
--   - لا تعديل على إجمالي الحجز ولا على أي جدول آخر عدا audit_logs (أثر تدقيقي).
--   - idempotent: إعادة التشغيل لا تُغيّر شيئًا بعد أول تطبيق ناجح.
--   - أثر تدقيقي في audit_logs (old_values/new_values) لكل تذكرة عُدّلت.
--   - النسخة الاحتياطية وخطة التراجع: الملف المرافق ..._rollback.sql
-- =====================================================================
SET NAMES utf8mb4;

-- 1) حصر التذاكر المستهدفة وحساب الحصة الجديدة (بلا كتابة على الجداول الأساسية)
DROP TEMPORARY TABLE IF EXISTS tmp_ticket_amount_fix;
CREATE TEMPORARY TABLE tmp_ticket_amount_fix (
  ticket_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
  booking_id BIGINT UNSIGNED NOT NULL,
  old_amount DECIMAL(14,2) NOT NULL,
  new_amount DECIMAL(14,2) NOT NULL
) ENGINE=InnoDB;

INSERT INTO tmp_ticket_amount_fix (ticket_id, booking_id, old_amount, new_amount)
SELECT t.id,
       t.booking_id,
       t.amount,
       CASE
         WHEN ROW_NUMBER() OVER (PARTITION BY t.booking_id ORDER BY t.id) = agg.n
           THEN ROUND(b.total_amount - ROUND(b.total_amount / agg.n, 2) * (agg.n - 1), 2)
         ELSE ROUND(b.total_amount / agg.n, 2)
       END AS new_amount
  FROM tickets t
  INNER JOIN bookings b ON b.id = t.booking_id
  INNER JOIN (
      SELECT booking_id, COUNT(*) AS n, SUM(amount) AS s
        FROM tickets
       GROUP BY booking_id
  ) agg ON agg.booking_id = t.booking_id
 WHERE ABS(agg.s - b.total_amount) > 0.009;

-- 2) توثيق الأثر التدقيقي قبل التعديل
INSERT INTO audit_logs (user_id, company_id, action, entity_type, entity_id, old_values, new_values, created_at)
SELECT NULL,
       b.company_id,
       'data_correction_ticket_amount',
       'ticket',
       f.ticket_id,
       JSON_OBJECT('amount', f.old_amount, 'booking_id', f.booking_id),
       JSON_OBJECT('amount', f.new_amount, 'booking_id', f.booking_id, 'reason', 'FIN-TKT-02 redistribute booking total across tickets'),
       NOW()
  FROM tmp_ticket_amount_fix f
  INNER JOIN bookings b ON b.id = f.booking_id;

-- 3) تطبيق التصحيح (UPDATE فقط، بلا حذف)
UPDATE tickets t
  INNER JOIN tmp_ticket_amount_fix f ON f.ticket_id = t.id
   SET t.amount = f.new_amount
 WHERE t.amount <> f.new_amount;

DROP TEMPORARY TABLE IF EXISTS tmp_ticket_amount_fix;

-- 4) تحقق: لا يبقى أي حجز لديه تذاكر ومجموعها يخالف إجماليه
SELECT b.id AS booking_id, b.booking_number, b.total_amount,
       COUNT(t.id) AS ticket_count, IFNULL(SUM(t.amount), 0) AS tickets_sum,
       (IFNULL(SUM(t.amount), 0) - b.total_amount) AS diff
  FROM bookings b
  INNER JOIN tickets t ON t.booking_id = b.id
 GROUP BY b.id, b.booking_number, b.total_amount
HAVING ABS(diff) > 0.009;

SELECT 'MIG25_FIX_HISTORICAL_TICKET_AMOUNTS_OK' AS migration_status;

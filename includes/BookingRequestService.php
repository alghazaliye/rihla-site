<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إدارة طلبات الإلغاء والتعديل وتغيير المسار على الحجوزات/التذاكر.
 *
 * - الوكيل يقدّم الطلب على حجز يملكه (أو على حجز شركته إن كان موظفًا مخوّلًا).
 * - الشركة (company_admin/booking_officer) تراجع وتقرّر وتنفّذ لطلبات حجوزاتها.
 * - مدير النظام يراجع مركزياً طلبات كل الشركات.
 * - تُحتسب الغرامات من سياسة الرسوم المطبّقة (شركة ← عام) وتُخزَّن لقطة منها مع الطلب.
 */
final class BookingRequestService
{
    private AuditLogger $audit;
    private NotificationService $notifications;

    public function __construct(private Database $database, private BookingService $bookingService)
    {
        $this->audit = new AuditLogger($database);
        $this->notifications = new NotificationService($database);
    }

    /**
     * سياسة الرسوم المطبّقة: سياسة الشركة إن وُجدت، وإلا السياسة العامة للمنصة.
     *
     * @return array<string, mixed>
     */
    public function policy(?int $companyId): array
    {
        $platform = $this->one('SELECT * FROM platform_fee_policy WHERE id = 1') ?? [];
        $company = $companyId === null ? null : $this->one('SELECT * FROM company_fee_policies WHERE company_id = :company_id', ['company_id' => $companyId]);
        // أولوية التطبيق: سياسة الشركة إن وُجدت ومفعّلة وضمن مدّتها، وإلا السياسة العامة للمنصة.
        $useCompany = $company !== null && self::policyRowActive($company);
        $effective = $useCompany ? $company : $platform;
        return array_merge(self::normalizePolicyRow($effective, $useCompany ? $companyId : null), [
            'source' => $useCompany ? 'company' : 'platform',
            'scope' => $useCompany ? 'company' : 'platform',
            'company_id' => $companyId,
            'platform' => self::normalizePolicyRow($platform, null),
            'company' => $company === null ? null : self::normalizePolicyRow($company, $companyId),
            'tiers' => $this->tiersFor($useCompany ? $companyId : null),
        ]);
    }

    /**
     * يحفظ سياسة رسوم مستقلة للشركة دون التأثير على الشركات الأخرى.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function saveCompanyPolicy(array $actor, int $companyId, array $input): array
    {
        $this->assertPermission($actor, ['manage_fee_policies', 'manage_platform_policies']);
        TenantScope::assertCompanyAccess($actor, $companyId);
        $pdo = $this->database->pdo();
        $current = $this->one('SELECT * FROM company_fee_policies WHERE company_id = :company_id', ['company_id' => $companyId]) ?? [];
        // الحقول غير المُرسلة من الواجهة تحافظ على قيمها الحالية بدل تصفيرها.
        $data = $this->validatedPolicy($input, $current);
        $columns = array_keys($data);
        $placeholders = ':' . implode(', :', $columns);
        $assignments = implode(', ', array_map(static fn (string $column): string => $column . ' = VALUES(' . $column . ')', $columns));
        $pdo->prepare(
            'INSERT INTO company_fee_policies (company_id, ' . implode(', ', $columns) . ', updated_by_user_id)'
            . ' VALUES (:company_id, ' . $placeholders . ', :updated_by_user_id)'
            . ' ON DUPLICATE KEY UPDATE ' . $assignments . ', updated_by_user_id = VALUES(updated_by_user_id)'
        )->execute($data + ['company_id' => $companyId, 'updated_by_user_id' => (int) $actor['id']]);
        $this->audit->log((int) $actor['id'], $companyId, 'company_fee_policy_updated', 'company', $companyId, $current === [] ? null : self::normalizePolicyRow($current, $companyId), self::normalizePolicyRow($data, $companyId));
        return $this->policy($companyId);
    }

    /**
     * يحفظ السياسة العامة (لكل المنصة).
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function savePlatformPolicy(array $actor, array $input): array
    {
        $this->assertPermission($actor, ['manage_platform_policies']);
        $pdo = $this->database->pdo();
        $current = $this->one('SELECT * FROM platform_fee_policy WHERE id = 1') ?? [];
        $data = $this->validatedPolicy($input, $current);
        $assignments = implode(', ', array_map(static fn (string $column): string => $column . ' = :' . $column, array_keys($data)));
        $pdo->prepare('UPDATE platform_fee_policy SET ' . $assignments . ', updated_by_user_id = :updated_by_user_id WHERE id = 1')
            ->execute($data + ['updated_by_user_id' => (int) $actor['id']]);
        $this->audit->log((int) $actor['id'], null, 'platform_fee_policy_updated', 'platform', 1, self::normalizePolicyRow($current, null), self::normalizePolicyRow($data, null));
        return $this->policy(null);
    }

    /**
     * يتحقق من أن صف السياسة مفعّل وضمن مدّته الزمنية (effective_from/effective_to).
     * الحدود شاملة: التاريخ الحالي مسموح عند بلوغ effective_from وقبل تجاوز effective_to.
     *
     * @param array<string, mixed> $row
     */
    private static function policyRowActive(array $row): bool
    {
        if ($row === [] || (int) ($row['is_active'] ?? 1) !== 1) {
            return false;
        }
        $now = time();
        $from = trim((string) ($row['effective_from'] ?? ''));
        if ($from !== '') {
            $ts = strtotime($from);
            if ($ts !== false && $ts > $now) {
                return false;
            }
        }
        $to = trim((string) ($row['effective_to'] ?? ''));
        if ($to !== '') {
            $ts = strtotime($to);
            if ($ts !== false && $ts < $now) {
                return false;
            }
        }
        return true;
    }

    /**
     * شرائح النطاق المطبّق: شرائح الشركة إن وُجدت، وإلا شرائح المنصة العامة.
     *
     * @return list<array<string, mixed>>
     */
    private function tiersFor(?int $companyId): array
    {
        if ($companyId !== null) {
            $rows = $this->all(
                'SELECT * FROM fee_policy_tiers WHERE scope = \'company\' AND company_id = :company_id AND is_active = 1 ORDER BY request_type, position, hours_from',
                ['company_id' => $companyId]
            );
            if ($rows !== []) {
                return $rows;
            }
        }
        return $this->all('SELECT * FROM fee_policy_tiers WHERE scope = \'platform\' AND is_active = 1 ORDER BY request_type, position, hours_from');
    }

    /**
     * شرائح النطاق المطلوب كما هي محفوظة (بلا رجوع احتياطي)، مجمّعة حسب نوع العملية،
     * لتعرضها شاشة إدارة الشرائح لكل نطاق على حدة.
     *
     * @param array<string, mixed> $actor
     * @return array<string, list<array<string, mixed>>>
     */
    public function tiers(array $actor, string $scope, ?int $companyId = null): array
    {
        if (!in_array($scope, ['platform', 'company'], true)) {
            Response::error('نطاق السياسة غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        $this->assertPermission($actor, ['manage_fee_policies', 'manage_platform_policies']);
        if ($scope === 'company') {
            if ($companyId === null) {
                Response::error('حدّد الشركة المطلوبة.', 'VALIDATION_ERROR', 422);
            }
            TenantScope::assertCompanyAccess($actor, $companyId);
        } else {
            $companyId = null;
        }
        $rows = $this->all(
            'SELECT * FROM fee_policy_tiers WHERE scope = :scope AND '
            . ($companyId === null ? 'company_id IS NULL' : 'company_id = :company_id')
            . ' ORDER BY request_type, position, hours_from',
            $companyId === null ? ['scope' => $scope] : ['scope' => $scope, 'company_id' => $companyId]
        );
        $grouped = [];
        foreach ($rows as $row) {
            $grouped[(string) $row['request_type']][] = $row;
        }
        return $grouped;
    }

    /**
     * يحفظ شرائح نوع عملية واحد لنطاق محدّد، مع منع التداخل والفجوات:
     * - تبدأ أول شريحة من 0 ساعة.
     * - كل شريحة تبدأ عند نهاية التي قبلها تمامًا (تغطية متّصلة).
     * - الشريحة الأخيرة مفتوحة بلا حد أعلى.
     * الحد الأدنى شامل (from <= h) والحد الأعلى غير شامل (h < to).
     *
     * @param array<string, mixed> $actor
     * @param list<array<string, mixed>> $tiers
     * @return list<array<string, mixed>>
     */
    public function saveTiers(array $actor, string $scope, ?int $companyId, string $requestType, array $tiers): array
    {
        if (!in_array($scope, ['platform', 'company'], true)) {
            Response::error('نطاق السياسة غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        if (!in_array($requestType, ['cancel', 'modify', 'route_change', 'time_change', 'reschedule', 'no_show', 'refund'], true)) {
            Response::error('نوع العملية غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        if ($scope === 'platform') {
            $this->assertPermission($actor, ['manage_platform_policies']);
            $companyId = null;
        } else {
            if ($companyId === null) {
                Response::error('حدّد الشركة المطلوبة.', 'VALIDATION_ERROR', 422);
            }
            $this->assertPermission($actor, ['manage_fee_policies', 'manage_platform_policies']);
            TenantScope::assertCompanyAccess($actor, $companyId);
        }

        // تجهيز الشرائح والتحقق من قيمها.
        $normalized = [];
        foreach ($tiers as $tier) {
            if (!is_array($tier)) {
                continue;
            }
            $from = filter_var($tier['hours_from'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            if ($from === false) {
                Response::error('قيمة «من ساعة» غير صحيحة.', 'VALIDATION_ERROR', 422);
            }
            $toRaw = $tier['hours_to'] ?? null;
            $to = ($toRaw === null || $toRaw === '') ? null : filter_var($toRaw, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            if ($to === false) {
                Response::error('قيمة «إلى ساعة» غير صحيحة.', 'VALIDATION_ERROR', 422);
            }
            $method = in_array((string) ($tier['calc_method'] ?? 'percent'), ['percent', 'fixed', 'free'], true) ? (string) $tier['calc_method'] : 'percent';
            $percent = filter_var($tier['fee_percent'] ?? 0, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0, 'max_range' => 100]]);
            $fixed = filter_var($tier['fee_fixed'] ?? 0, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            $normalized[] = [
                'hours_from' => (float) $from,
                'hours_to' => $to === null ? null : (float) $to,
                'calc_method' => $method,
                'fee_percent' => $percent === false ? 0.0 : (float) $percent,
                'fee_fixed' => $fixed === false ? 0.0 : (float) $fixed,
                'is_free' => $method === 'free' ? 1 : (int) (bool) ($tier['is_free'] ?? 0),
                'notes_ar' => $this->optionalText($tier['notes_ar'] ?? null, 500),
            ];
        }
        usort($normalized, static fn (array $a, array $b): int => $a['hours_from'] <=> $b['hours_from']);

        $count = count($normalized);
        if ($count > 0 && $normalized[0]['hours_from'] !== 0.0) {
            Response::error('يجب أن تبدأ أول شريحة من 0 ساعة.', 'VALIDATION_ERROR', 422);
        }
        $cursor = 0.0;
        foreach ($normalized as $i => $tier) {
            if ($tier['hours_from'] !== $cursor) {
                Response::error('هناك تداخل أو فجوة بين الشرائح؛ يجب أن تكون متّصلة وتغطي كامل المدى بلا تكرار.', 'VALIDATION_ERROR', 422);
            }
            $to = $tier['hours_to'];
            if ($i === $count - 1) {
                if ($to !== null) {
                    Response::error('يجب أن تكون الشريحة الأخيرة مفتوحة بلا حد أعلى.', 'VALIDATION_ERROR', 422);
                }
            } else {
                if ($to === null) {
                    Response::error('شريحة واحدة فقط يمكن أن تكون بلا حد أعلى (يجب أن تكون الأخيرة).', 'VALIDATION_ERROR', 422);
                }
                if ($to <= $tier['hours_from']) {
                    Response::error('الحد الأعلى للشريحة يجب أن يكون أكبر من حدّها الأدنى.', 'VALIDATION_ERROR', 422);
                }
                $cursor = $to;
            }
        }

        $pdo = $this->database->pdo();
        $pdo->beginTransaction();
        try {
            $delete = $pdo->prepare(
                'DELETE FROM fee_policy_tiers WHERE scope = :scope AND request_type = :request_type AND '
                . ($companyId === null ? 'company_id IS NULL' : 'company_id = :company_id')
            );
            $deleteParams = ['scope' => $scope, 'request_type' => $requestType];
            if ($companyId !== null) {
                $deleteParams['company_id'] = $companyId;
            }
            $delete->execute($deleteParams);
            $insert = $pdo->prepare(
                'INSERT INTO fee_policy_tiers (scope, company_id, request_type, position, hours_from, hours_to, calc_method, fee_percent, fee_fixed, is_free, is_active, notes_ar)
                 VALUES (:scope, :company_id, :request_type, :position, :hours_from, :hours_to, :calc_method, :fee_percent, :fee_fixed, :is_free, 1, :notes_ar)'
            );
            foreach ($normalized as $i => $tier) {
                $insert->execute([
                    'scope' => $scope,
                    'company_id' => $companyId,
                    'request_type' => $requestType,
                    'position' => $i,
                    'hours_from' => number_format($tier['hours_from'], 2, '.', ''),
                    'hours_to' => $tier['hours_to'] === null ? null : number_format($tier['hours_to'], 2, '.', ''),
                    'calc_method' => $tier['calc_method'],
                    'fee_percent' => number_format($tier['fee_percent'], 3, '.', ''),
                    'fee_fixed' => number_format($tier['fee_fixed'], 2, '.', ''),
                    'is_free' => $tier['is_free'],
                    'notes_ar' => $tier['notes_ar'],
                ]);
            }
            $pdo->commit();
        } catch (\Throwable $exception) {
            $pdo->rollBack();
            throw $exception;
        }
        $this->audit->log((int) $actor['id'], $companyId, 'fee_tiers_updated', 'fee_policy_tiers', null, null, ['scope' => $scope, 'request_type' => $requestType, 'count' => $count]);

        $where = 'scope = :scope AND request_type = :request_type AND ' . ($companyId === null ? 'company_id IS NULL' : 'company_id = :company_id');
        $fetchParams = ['scope' => $scope, 'request_type' => $requestType];
        if ($companyId !== null) {
            $fetchParams['company_id'] = $companyId;
        }
        return $this->all('SELECT * FROM fee_policy_tiers WHERE ' . $where . ' ORDER BY position', $fetchParams);
    }

    /**
     * معاينة الرسوم محليًا للعرض للوكيل قبل تقديم الطلب (الحساب النهائي يتم على الخادم عند الإنشاء).
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function previewFees(array $actor, int $bookingId, string $type): array
    {
        if (!in_array($type, ['cancel', 'modify', 'route_change', 'time_change', 'reschedule', 'no_show', 'refund'], true)) {
            Response::error('نوع العملية غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        $pdo = $this->database->pdo();
        $booking = $this->oneOn(
            $pdo,
            'SELECT b.id, b.company_id, b.agent_id, b.status, b.total_amount, b.currency_id, t.departure_at FROM bookings b INNER JOIN trips t ON t.id = b.trip_id WHERE b.id = :id LIMIT 1',
            ['id' => $bookingId]
        );
        if ($booking === null) {
            Response::error('الحجز غير موجود.', 'NOT_FOUND', 404);
        }
        $this->assertBookingScope($actor, $booking);
        $policy = $this->policy((int) $booking['company_id']);
        $ticket = $this->ticketAmount($pdo, $bookingId, (float) $booking['total_amount']);
        $hours = round((strtotime((string) $booking['departure_at']) - time()) / 3600, 2);
        $computed = $this->computePenalty($type, $ticket, $policy, 0.0, $hours);
        return $computed + [
            'policy_source' => $policy['source'],
            'ticket_amount' => $ticket,
            'currency_id' => (int) $booking['currency_id'],
        ];
    }

    /**
     * ينشئ طلب إلغاء/تعديل/تغيير مسار على حجز ضمن نطاق مقدّم الطلب.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function create(array $actor, array $input): array
    {
        $type = (string) ($input['request_type'] ?? '');
        if (!in_array($type, ['cancel', 'modify', 'route_change', 'time_change', 'reschedule', 'refund', 'no_show'], true)) {
            Response::error('نوع الطلب غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        $bookingId = filter_var($input['booking_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        if ($bookingId === false) {
            Response::error('معرّف الحجز مطلوب.', 'VALIDATION_ERROR', 422);
        }
        $reason = $this->optionalText($input['reason'] ?? null, 500);
        if ($reason === null || mb_strlen($reason) < 3) {
            Response::error('اكتب سببًا واضحًا للطلب (3 أحرف على الأقل).', 'VALIDATION_ERROR', 422);
        }
        $changes = is_array($input['requested_changes'] ?? null) ? $input['requested_changes'] : [];

        // الصلاحية حسب نوع الطلب.
        $permMap = ['cancel' => 'request_cancel', 'modify' => 'request_modify', 'route_change' => 'request_route_change', 'time_change' => 'request_time_change', 'reschedule' => 'request_reschedule', 'refund' => 'request_refund', 'no_show' => 'manage_agent_requests'];
        $this->assertPermission($actor, [$permMap[$type], 'manage_agent_requests', 'manage_platform_requests']);

        return $this->database->transaction(function (PDO $pdo) use ($actor, $type, $bookingId, $reason, $changes): array {
            $booking = $this->oneOn(
                $pdo,
                'SELECT b.id, b.booking_number, b.company_id, b.trip_id, b.agent_id, b.status, b.subtotal_amount, b.total_amount, b.tax_rate, b.currency_id, t.departure_at
                 FROM bookings b INNER JOIN trips t ON t.id = b.trip_id WHERE b.id = :id FOR UPDATE',
                ['id' => $bookingId]
            );
            if ($booking === null) {
                Response::error('الحجز غير موجود.', 'NOT_FOUND', 404);
            }
            $this->assertBookingScope($actor, $booking);
            if (!in_array((string) $booking['status'], ['pending', 'confirmed'], true)) {
                Response::error('لا يمكن تقديم طلب لحجز مكتمل أو ملغى.', 'BOOKING_CLOSED', 409);
            }
            // المنع مقصور على الطلبات التي لم يُبتّ فيها بعد (جديدة أو قيد الدراسة)،
            // أما الطلبات المقبولة فلا تحجب تقديم طلب جديد على الحجز نفسه.
            $open = $this->oneOn(
                $pdo,
                "SELECT id FROM booking_requests WHERE booking_id = :booking_id AND request_type = :type AND status IN ('new','under_review') LIMIT 1",
                ['booking_id' => $bookingId, 'type' => $type]
            );
            if ($open !== null) {
                Response::error('يوجد طلب مماثل قيد المعالجة على هذا الحجز.', 'REQUEST_EXISTS', 409);
            }

            $policy = $this->policy((int) $booking['company_id']);
            $allowedKey = ['cancel' => 'allow_cancel', 'modify' => 'allow_modify', 'route_change' => 'allow_route_change', 'time_change' => 'allow_reschedule', 'reschedule' => 'allow_reschedule', 'refund' => 'refund_enabled', 'no_show' => 'no_show_enabled'][$type];
            if ((int) ($policy[$allowedKey] ?? 1) !== 1) {
                Response::error('هذا النوع من الطلبات غير مسموح حسب سياسة الشركة.', 'REQUEST_NOT_ALLOWED', 403);
            }
            // الساعات المتبقية حتى انطلاق الرحلة من وقت الخادم (لا يُعتمد وقت المتصفح إطلاقًا).
            $remainingHours = round((strtotime((string) $booking['departure_at']) - time()) / 3600, 2);
            // أدنى مهلة مسموحة قبل السفر حسب النوع (الاسترداد وعدم الحضور بلا مهلة مسبقة).
            $minHours = 0;
            if ($type === 'cancel') {
                $minHours = (int) $policy['cancel_min_hours_before'];
            } elseif (in_array($type, ['reschedule', 'time_change'], true)) {
                $minHours = (int) $policy['reschedule_min_hours_before'];
            } elseif (in_array($type, ['modify', 'route_change'], true)) {
                $minHours = (int) $policy['modify_min_hours_before'];
            }
            if ($minHours > 0 && $remainingHours < $minHours) {
                Response::error("لا يمكن تقديم الطلب قبل أقل من {$minHours} ساعة من موعد السفر.", 'REQUEST_WINDOW_CLOSED', 409);
            }
            // نافذة الاسترداد: لا يُقبل طلب الاسترداد بعد انقضاء فترته المحددة في السياسة.
            $refundPeriod = (int) ($policy['refund_period_hours'] ?? 0);
            if ($type === 'refund' && $refundPeriod > 0 && $remainingHours > $refundPeriod) {
                Response::error('انقضت فترة الاسترداد المسموح بها حسب السياسة.', 'REFUND_WINDOW_CLOSED', 409);
            }

            $ticketAmount = $this->ticketAmount($pdo, $bookingId, (float) $booking['total_amount']);
            $paxCount = $this->passengerCount($pdo, $bookingId);

            // الرحلة/المقطع البديل وفرق السعر: مطلوب لتغيير المسار وتعديل الوقت والتأجيل.
            $newTripId = null;
            $newSegmentId = null;
            $priceDifference = 0.0;
            if (in_array($type, ['route_change', 'time_change', 'reschedule'], true)) {
                $newTripId = filter_var($changes['new_trip_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
                $newSegmentId = filter_var($changes['new_segment_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
                if ($newTripId === false || $newSegmentId === false) {
                    Response::error('حدّد الرحلة والمقطع البديلين.', 'VALIDATION_ERROR', 422);
                }
                $newTripId = (int) $newTripId;
                $newSegmentId = (int) $newSegmentId;
                $newTrip = $this->tripSegmentPrice($pdo, $newTripId, $newSegmentId);
                if ($newTrip === null) {
                    Response::error('الرحلة البديلة غير متاحة للحجز.', 'BOOKING_CLOSED', 409);
                }
                $current = $this->bookingContext($pdo, $bookingId);
                if ($current !== null && (int) $current['trip_id'] === $newTripId && (int) $current['segment_id'] === $newSegmentId) {
                    Response::error('الرحلة البديلة مطابقة للحجز الحالي.', 'VALIDATION_ERROR', 422);
                }
                $newSubtotal = round((float) $newTrip['amount'] * $paxCount, 2);
                $newTax = round($newSubtotal * ((float) ($booking['tax_rate'] ?? 0) / 100), 2);
                $priceDifference = round($newSubtotal + $newTax - (float) $booking['total_amount'], 2);
            }

            // التحقق المبدئي من المقاعد المطلوبة إن وُجدت (تعديل المقاعد أو مع الرحلة البديلة).
            $seatCodes = [];
            if (is_array($changes['seats'] ?? null)) {
                foreach ($changes['seats'] as $seat) {
                    $code = is_array($seat) ? ($seat['seat_code'] ?? '') : $seat;
                    $code = Security::cleanText((string) $code, 16);
                    if ($code !== '') {
                        $seatCodes[] = $code;
                    }
                }
            }
            if ($type === 'modify' && $seatCodes !== []) {
                $context = $this->bookingContext($pdo, $bookingId);
                if ($context !== null) {
                    $resolved = $this->resolveSeatCodes($pdo, (int) $context['trip_id'], (int) $context['bus_id'], $seatCodes, (int) $context['origin_stop_order'], (int) $context['destination_stop_order'], $bookingId);
                    if (count($resolved) !== $paxCount) {
                        Response::error('يجب اختيار مقعد بديل لكل مسافر.', 'VALIDATION_ERROR', 422);
                    }
                }
            }
            if (in_array($type, ['route_change', 'time_change', 'reschedule'], true) && $seatCodes !== []) {
                if (count($seatCodes) !== $paxCount) {
                    Response::error('يجب اختيار مقعد بديل لكل مسافر في الرحلة الجديدة.', 'VALIDATION_ERROR', 422);
                }
                $newTrip = $this->tripSegmentPrice($pdo, (int) $newTripId, (int) $newSegmentId);
                $this->resolveSeatCodes($pdo, (int) $newTripId, (int) $newTrip['bus_id'], $seatCodes, (int) $newTrip['origin_order'], (int) $newTrip['destination_order']);
            }

            // العمولة المسجّلة على الحجز (للعرض كعمولة مستحقة؛ لا تُخصم مرتين عند التنفيذ).
            $commissionStmt = $pdo->prepare('SELECT COALESCE(SUM(amount), 0) FROM agent_commissions WHERE booking_id = :booking_id');
            $commissionStmt->execute(['booking_id' => $bookingId]);
            $commissionDue = round((float) $commissionStmt->fetchColumn(), 2);

            $computed = $this->computePenalty($type, $ticketAmount, $policy, $priceDifference, $remainingHours, $commissionDue);
            $penalty = $computed['penalty'];
            $refund = $computed['refund'];
            $extra = $computed['extra'];
            $refundable = $computed['refundable'];
            // نسبة الغرامة الفعلية تُعرض فقط لعمليات الإلغاء/عدم الحضور المبنية على نسبة.
            $penaltyRate = (in_array($type, ['cancel', 'no_show'], true) && $ticketAmount > 0) ? round($computed['penalty'] / $ticketAmount * 100, 3) : 0.0;
            // لقطة السياسة تُثبّت مكوّنات الحساب لحظة الطلب حتى لا تتغيّر حسابات الطلبات القديمة.
            $snapshot = array_merge($policy, ['applied' => [
                'method' => $computed['method'],
                'tier_id' => $computed['tier_id'],
                'tier_label' => $computed['tier_label'],
                'remaining_hours' => $remainingHours,
                'ticket_amount' => $ticketAmount,
                'penalty' => $penalty,
                'price_difference' => $priceDifference,
                'commission_due' => $commissionDue,
                'computed_at' => date('Y-m-d H:i:s'),
            ]]);

            $requestNumber = $this->newRequestNumber($pdo);
            $summary = $this->bookingSummary($pdo, $booking);

            $insert = $pdo->prepare(
                "INSERT INTO booking_requests (request_number, booking_id, trip_id, new_trip_id, new_segment_id, company_id, agent_id, requested_by_user_id, request_type, status, current_summary, requested_changes_json, reason, ticket_amount, penalty_rate, penalty_amount, computed_penalty_amount, applied_tier_id, applied_tier_label, remaining_hours, commission_due_amount, refund_amount, price_difference, extra_amount, refundable_amount, currency_id, fee_snapshot_json, refund_status)
                 VALUES (:request_number, :booking_id, :trip_id, :new_trip_id, :new_segment_id, :company_id, :agent_id, :requested_by, :type, 'new', :summary, :changes, :reason, :ticket_amount, :penalty_rate, :penalty_amount, :computed_penalty_amount, :applied_tier_id, :applied_tier_label, :remaining_hours, :commission_due_amount, :refund_amount, :price_difference, :extra_amount, :refundable_amount, :currency_id, :fee_snapshot, 'none')"
            );
            $insert->execute([
                'request_number' => $requestNumber,
                'booking_id' => $bookingId,
                'trip_id' => (int) $booking['trip_id'],
                'new_trip_id' => $newTripId,
                'new_segment_id' => $newSegmentId,
                'company_id' => (int) $booking['company_id'],
                'agent_id' => $booking['agent_id'] === null ? null : (int) $booking['agent_id'],
                'requested_by' => (int) $actor['id'],
                'type' => $type,
                'summary' => $summary,
                'changes' => json_encode($changes, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES),
                'reason' => $reason,
                'ticket_amount' => number_format($ticketAmount, 2, '.', ''),
                'penalty_rate' => number_format($penaltyRate, 3, '.', ''),
                'penalty_amount' => number_format($penalty, 2, '.', ''),
                'computed_penalty_amount' => number_format($penalty, 2, '.', ''),
                'applied_tier_id' => $computed['tier_id'],
                'applied_tier_label' => $computed['tier_label'],
                'remaining_hours' => number_format($remainingHours, 2, '.', ''),
                'commission_due_amount' => number_format($commissionDue, 2, '.', ''),
                'refund_amount' => number_format($refund, 2, '.', ''),
                'price_difference' => number_format($priceDifference, 2, '.', ''),
                'extra_amount' => number_format($extra, 2, '.', ''),
                'refundable_amount' => number_format($refundable, 2, '.', ''),
                'currency_id' => (int) $booking['currency_id'],
                'fee_snapshot' => json_encode($snapshot, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES),
            ]);
            $requestId = (int) $pdo->lastInsertId();
            $this->logAction($pdo, $requestId, 'created', null, 'new', $actor, $reason);
            $this->audit->log((int) $actor['id'], (int) $booking['company_id'], 'booking_request_created', 'booking_request', $requestId, null, ['type' => $type, 'booking_id' => $bookingId, 'extra_amount' => $extra, 'refundable_amount' => $refundable]);
            $this->notifications->sendToBookingManagers((int) $booking['company_id'], 'طلب جديد من وكيل', "تم تقديم طلب {$this->typeLabel($type)} على الحجز {$booking['booking_number']}.", $requestId, (int) $actor['id'], 'booking_request', 'booking_request');
            if ($extra > 0) {
                $this->notifications->send((int) $actor['id'], (int) $booking['company_id'], 'booking_request_fee', 'مبلغ إضافي مطلوب للطلب ' . $requestNumber, "يتطلب هذا الطلب سداد مبلغ إضافي قدره " . number_format($extra, 2) . " عند الموافقة والتنفيذ.", 'booking_request', $requestId);
            }
            return $this->requestDetails($pdo, $requestId);
        });
    }

    /**
     * قائمة الطلبات حسب نطاق المستخدم.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $filters
     * @return list<array<string, mixed>>
     */
    public function listFor(array $actor, array $filters = []): array
    {
        $pdo = $this->database->pdo();
        $params = [];
        $conditions = [];
        // نطاق الرؤية: الوكيل يرى طلباته، والشركة ترى طلباتها، والمدير العام يرى الكل.
        if (!empty($actor['agent_id'])) {
            $conditions[] = 'br.agent_id = :agent_id';
            $params['agent_id'] = (int) $actor['agent_id'];
        } else {
            $scope = TenantScope::companyIdFor($actor);
            if (TenantScope::isSuperAdmin($actor)) {
                // المدير العام: بلا قيد شركة افتراضيًا.
            } elseif ($scope !== null) {
                $conditions[] = 'br.company_id = :company_id';
                $params['company_id'] = $scope;
            } else {
                Response::error('لا تملك صلاحية مشاهدة الطلبات.', 'FORBIDDEN', 403);
            }
        }
        // فلتر شركة النقل يُطبَّق فوق النطاق: للمدير العام، ولتصفية طلبات الوكيل حسب الشركة.
        if (!empty($filters['company_id'])) {
            $conditions[] = 'br.company_id = :filter_company_id';
            $params['filter_company_id'] = (int) $filters['company_id'];
        }
        if (!empty($filters['status']) && in_array((string) $filters['status'], ['new', 'under_review', 'approved', 'rejected', 'executed', 'cancelled'], true)) {
            $conditions[] = 'br.status = :status';
            $params['status'] = (string) $filters['status'];
        }
        if (!empty($filters['request_type']) && in_array((string) $filters['request_type'], ['cancel', 'modify', 'route_change', 'time_change', 'reschedule', 'refund', 'no_show'], true)) {
            $conditions[] = 'br.request_type = :request_type';
            $params['request_type'] = (string) $filters['request_type'];
        }
        if (!empty($filters['date_from'])) {
            $conditions[] = 'br.created_at >= :date_from';
            $params['date_from'] = (string) $filters['date_from'] . ' 00:00:00';
        }
        if (!empty($filters['date_to'])) {
            $conditions[] = 'br.created_at <= :date_to';
            $params['date_to'] = (string) $filters['date_to'] . ' 23:59:59';
        }
        $where = $conditions === [] ? '1=1' : implode(' AND ', $conditions);
        $limit = max(1, min(500, (int) ($filters['limit'] ?? 200)));
        $statement = $pdo->prepare(
            "SELECT br.id, br.request_number, br.booking_id, br.company_id, br.request_type, br.status, br.current_summary, br.reason, br.decision_reason, br.ticket_amount, br.penalty_rate, br.penalty_amount, br.computed_penalty_amount, br.approved_penalty_amount, br.penalty_adjustment_reason, br.applied_tier_id, br.applied_tier_label, br.remaining_hours, br.commission_due_amount, br.no_show, br.refund_amount, br.price_difference, br.extra_amount, br.refundable_amount, br.refund_status, br.created_at, br.handled_at, br.executed_at, br.updated_at,
                    b.booking_number, b.status AS booking_status, co.trade_name AS company_name, co.logo_path AS company_logo, cu.code AS currency_code, cu.symbol_ar AS currency_symbol,
                    ntc.id AS new_company_id, ntc.trade_name AS new_company_name, ntc.logo_path AS new_company_logo,
                    ag.agent_code, au.profile_image_path AS agent_image, u.full_name AS requested_by_name,
                    t.trip_number, t.departure_at,
                    nt.trip_number AS new_trip_number, nt.departure_at AS new_departure_at,
                    (SELECT p.full_name_ar FROM booking_passengers bp INNER JOIN passengers p ON p.id = bp.passenger_id WHERE bp.booking_id = br.booking_id ORDER BY bp.id LIMIT 1) AS passenger_name
             FROM booking_requests br
             INNER JOIN bookings b ON b.id = br.booking_id
             LEFT JOIN trips t ON t.id = b.trip_id
             LEFT JOIN trips nt ON nt.id = br.new_trip_id
             LEFT JOIN companies co ON co.id = br.company_id
             LEFT JOIN companies ntc ON ntc.id = nt.company_id
             LEFT JOIN currencies cu ON cu.id = br.currency_id
             LEFT JOIN agents ag ON ag.id = br.agent_id
             LEFT JOIN users au ON au.id = ag.user_id
             LEFT JOIN users u ON u.id = br.requested_by_user_id
             WHERE {$where} ORDER BY br.created_at DESC LIMIT {$limit}"
        );
        $statement->execute($params);
        return $statement->fetchAll();
    }

    /**
     * تفاصيل طلب مع سجل الإجراءات.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function details(array $actor, int $requestId): array
    {
        $pdo = $this->database->pdo();
        $request = $this->requestRow($pdo, $requestId);
        $this->assertRequestScope($actor, $request);
        return $this->requestDetails($pdo, $requestId);
    }

    /**
     * قرار المراجعة: قيد الدراسة / قبول / رفض.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function decide(array $actor, int $requestId, string $decision, array $input): array
    {
        if (!in_array($decision, ['under_review', 'approve', 'reject'], true)) {
            Response::error('قرار غير صحيح.', 'VALIDATION_ERROR', 422);
        }
        $this->assertPermission($actor, ['manage_agent_requests', 'approve_agent_requests', 'manage_platform_requests']);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $requestId, $decision, $input): array {
            $request = $this->requestRow($pdo, $requestId, true);
            $this->assertRequestManageScope($actor, $request);
            $fromStatus = (string) $request['status'];
            if (!in_array($fromStatus, ['new', 'under_review'], true)) {
                Response::error('لا يمكن تعديل قرار طلب تم معالجته.', 'INVALID_STATE', 409);
            }
            $map = ['under_review' => 'under_review', 'approve' => 'approved', 'reject' => 'rejected'];
            $toStatus = $map[$decision];
            $decisionReason = $this->optionalText($input['decision_reason'] ?? null, 500);
            if ($decision === 'reject' && ($decisionReason === null || mb_strlen($decisionReason) < 3)) {
                Response::error('اكتب سبب الرفض (3 أحرف على الأقل).', 'VALIDATION_ERROR', 422);
            }
            $pdo->prepare('UPDATE booking_requests SET status = :status, decision_reason = :reason, handled_by_user_id = :handler, handled_at = NOW() WHERE id = :id')->execute([
                'status' => $toStatus,
                'reason' => $decisionReason ?? $request['decision_reason'],
                'handler' => (int) $actor['id'],
                'id' => $requestId,
            ]);
            $this->logAction($pdo, $requestId, 'decision_' . $decision, $fromStatus, $toStatus, $actor, $decisionReason);
            $this->audit->log((int) $actor['id'], $request['company_id'] === null ? null : (int) $request['company_id'], 'booking_request_' . $decision, 'booking_request', $requestId, ['status' => $fromStatus], ['status' => $toStatus]);
            $this->notifyRequester($pdo, $request, $toStatus, $decisionReason);
            return $this->requestDetails($pdo, $requestId);
        });
    }

    /**
     * تنفيذ الطلب المعتمد: إلغاء الحجز وإبطال التذاكر وإنشاء الاسترداد، أو تطبيق التعديلات.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function execute(array $actor, int $requestId): array
    {
        $this->assertPermission($actor, ['manage_agent_requests', 'approve_agent_requests', 'manage_platform_requests']);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $requestId): array {
            $request = $this->requestRow($pdo, $requestId, true);
            $this->assertRequestManageScope($actor, $request);
            // حارس التكرار (Idempotency): لا يُنفَّذ إلا طلب معتمد ولم يُنفَّذ سابقًا.
            if ((string) $request['status'] !== 'approved') {
                Response::error('لا يمكن التنفيذ إلا لطلب معتمد.', 'INVALID_STATE', 409);
            }
            $type = (string) $request['request_type'];
            $bookingId = (int) $request['booking_id'];
            $changes = json_decode((string) ($request['requested_changes_json'] ?? '{}'), true);
            $changes = is_array($changes) ? $changes : [];
            $refundStatus = 'none';

            if (in_array($type, ['cancel', 'refund', 'no_show'], true)) {
                // الإلغاء والاسترداد وعدم الحضور: تُحرَّر التذاكر ويُعاد المبلغ القابل للاسترداد
                // محسوبًا من الغرامة المعتمدة (لا من الأصلية) عند وجود تعديل إداري.
                $this->executeCancel($pdo, $request, (int) $actor['id']);
                if ($type === 'no_show') {
                    // عدم الحضور: يُسجَّل على الطلب فقط ولا يُلغى الحجز تلقائيًا قبل التحقق.
                    $request['no_show'] = 1;
                }
                $refundStatus = (float) $request['refund_amount'] > 0 ? 'refunded' : 'none';
            } else {
                $this->executeChange($pdo, $request, $changes, (int) $actor['id']);
                $extra = (float) ($request['extra_amount'] ?? 0);
                $refundable = (float) ($request['refundable_amount'] ?? 0);
                if ($extra > 0) {
                    $this->bookingService->settleAgentWallet($pdo, $bookingId, $extra, 'debit', 'مبلغ إضافي لتنفيذ طلب ' . $request['request_number'], (int) $actor['id']);
                } elseif ($refundable > 0) {
                    $this->bookingService->settleAgentWallet($pdo, $bookingId, $refundable, 'credit', 'استرداد فرق مبلغ لتنفيذ طلب ' . $request['request_number'], (int) $actor['id']);
                }
                $refundStatus = $refundable > 0 ? 'refunded' : 'none';
            }

            // يُثبَّت علم عدم الحضور على سجل الطلب عند التنفيذ (بعد التحقق الإداري، لا تلقائيًا).
            $noShowFlag = $type === 'no_show' ? 1 : (int) ($request['no_show'] ?? 0);
            $pdo->prepare("UPDATE booking_requests SET status = 'executed', executed_at = NOW(), refund_status = :refund_status, no_show = :no_show WHERE id = :id")->execute(['refund_status' => $refundStatus, 'no_show' => $noShowFlag, 'id' => $requestId]);
            $this->logAction($pdo, $requestId, 'executed', 'approved', 'executed', $actor, null);
            $this->audit->log((int) $actor['id'], $request['company_id'] === null ? null : (int) $request['company_id'], 'booking_request_executed', 'booking_request', $requestId, ['booking_id' => $bookingId], ['type' => $type, 'refund_status' => $refundStatus]);
            $this->notifyRequester($pdo, $request, 'executed', null);
            if ($request['company_id'] !== null) {
                $this->notifications->sendToBookingManagers((int) $request['company_id'], 'تنفيذ طلب الوكيل ' . $request['request_number'], "تم تنفيذ الطلب على الحجز {$request['booking_number']}.", $requestId, (int) $actor['id'], 'booking_request_executed', 'booking_request');
            }
            return $this->requestDetails($pdo, $requestId);
        });
    }

    /**
     * تقرير مجمّع للطلبات (لعدّها وماليّاتها) حسب نطاق المستخدم.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $filters
     * @return array<string, mixed>
     */
    public function report(array $actor, array $filters = []): array
    {
        $rows = $this->listFor($actor, $filters);
        $byStatus = [];
        $byType = [];
        $totalPenalty = 0.0;
        $totalRefund = 0.0;
        $totalTicket = 0.0;
        foreach ($rows as $row) {
            $byStatus[(string) $row['status']] = ($byStatus[(string) $row['status']] ?? 0) + 1;
            $byType[(string) $row['request_type']] = ($byType[(string) $row['request_type']] ?? 0) + 1;
            $totalPenalty += (float) $row['penalty_amount'];
            $totalRefund += (float) $row['refund_amount'];
            $totalTicket += (float) $row['ticket_amount'];
        }
        return [
            'total' => count($rows),
            'by_status' => $byStatus,
            'by_type' => $byType,
            'total_ticket_amount' => round($totalTicket, 2),
            'total_penalty_amount' => round($totalPenalty, 2),
            'total_refund_amount' => round($totalRefund, 2),
            'items' => $rows,
        ];
    }

    // ---------------------------------------------------------------------
    // التنفيذ الداخلي
    // ---------------------------------------------------------------------

    /**
     * تعديل الغرامة المعتمدة لطلب مع إلزام سبب التعديل وتسجيل القيم قبل/بعد وسجل التدقيق.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function adjustApprovedPenalty(array $actor, int $requestId, array $input): array
    {
        $this->assertPermission($actor, ['adjust_approved_penalty', 'manage_agent_requests', 'manage_platform_requests']);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $requestId, $input): array {
            $request = $this->requestRow($pdo, $requestId, true);
            $this->assertRequestManageScope($actor, $request);
            if (!in_array((string) $request['status'], ['new', 'under_review', 'approved'], true)) {
                Response::error('لا يمكن تعديل غرامة طلب منفّذ أو مرفوض.', 'INVALID_STATE', 409);
            }
            $amount = filter_var($input['approved_penalty_amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            if ($amount === false) {
                Response::error('قيمة الغرامة المعتمدة غير صحيحة.', 'VALIDATION_ERROR', 422);
            }
            $reason = $this->optionalText($input['penalty_adjustment_reason'] ?? null, 500);
            if ($reason === null || mb_strlen($reason) < 3) {
                Response::error('سبب تعديل الغرامة إلزامي (3 أحرف على الأقل).', 'VALIDATION_ERROR', 422);
            }
            $ticket = (float) $request['ticket_amount'];
            $approved = round((float) $amount, 2);
            if ($ticket > 0) {
                $approved = min($approved, round($ticket, 2));
            }
            $before = $request['approved_penalty_amount'] === null ? (float) $request['penalty_amount'] : (float) $request['approved_penalty_amount'];
            // إعادة حساب المسترد عند تغيير الغرامة لعمليات الإلغاء/الاسترداد/عدم الحضور.
            $recomputeRefund = in_array((string) $request['request_type'], ['cancel', 'refund', 'no_show'], true);
            $refund = ($recomputeRefund && $ticket > 0) ? max(0.0, round($ticket - $approved, 2)) : (float) $request['refund_amount'];
            $pdo->prepare(
                'UPDATE booking_requests SET approved_penalty_amount = :approved, penalty_adjustment_reason = :reason,
                 penalty_adjusted_by_user_id = :by, penalty_adjusted_at = NOW(), refund_amount = :refund WHERE id = :id'
            )->execute([
                'approved' => number_format($approved, 2, '.', ''),
                'reason' => $reason,
                'by' => (int) $actor['id'],
                'refund' => number_format($refund, 2, '.', ''),
                'id' => $requestId,
            ]);
            $this->logAction($pdo, $requestId, 'penalty_adjusted', (string) $request['status'], (string) $request['status'], $actor, $reason);
            $this->audit->log((int) $actor['id'], $request['company_id'] === null ? null : (int) $request['company_id'], 'booking_request_penalty_adjusted', 'booking_request', $requestId, ['approved_penalty' => $before], ['approved_penalty' => $approved, 'reason' => $reason]);
            return $this->requestDetails($pdo, $requestId);
        });
    }

    /**
     * سجل الغرامات: الطلبات التي لها غرامة محسوبة أو معتمدة، مع ملخّص مالي حسب نطاق المستخدم.
     *
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $filters
     * @return array<string, mixed>
     */
    public function penaltiesLog(array $actor, array $filters = []): array
    {
        $rows = $this->listFor($actor, $filters);
        $items = [];
        $totalComputed = 0.0;
        $totalApproved = 0.0;
        foreach ($rows as $row) {
            $computed = (float) ($row['computed_penalty_amount'] ?? $row['penalty_amount'] ?? 0);
            $approved = $row['approved_penalty_amount'] === null ? null : (float) $row['approved_penalty_amount'];
            if ($computed <= 0 && ($approved === null || $approved <= 0)) {
                continue;
            }
            $row['penalty_effective'] = round($approved ?? $computed, 2);
            $totalComputed += $computed;
            $totalApproved += $row['penalty_effective'];
            $items[] = $row;
        }
        return [
            'total' => count($items),
            'total_computed_penalty' => round($totalComputed, 2),
            'total_approved_penalty' => round($totalApproved, 2),
            'items' => $items,
        ];
    }

    /** @param array<string, mixed> $request */
    private function executeCancel(PDO $pdo, array $request, int $actorId): void
    {
        $bookingId = (int) $request['booking_id'];
        // المبلغ المسترد يُحسب من الغرامة المعتمدة إن وُجدت (الغرامة المعتمدة لا الأصلية)،
        // مع الحفاظ على قيمة مخزّنة صحيحة عند غياب قيمة التذكرة.
        $effectivePenalty = $request['approved_penalty_amount'] === null ? (float) $request['penalty_amount'] : (float) $request['approved_penalty_amount'];
        $ticket = (float) $request['ticket_amount'];
        $refundAmount = $ticket > 0 ? max(0.0, round($ticket - $effectivePenalty, 2)) : (float) $request['refund_amount'];
        $pdo->prepare("UPDATE bookings SET status = 'cancelled', cancelled_at = NOW(), cancellation_reason = :reason, payment_status = CASE WHEN :refund > 0 THEN 'refunded' ELSE payment_status END WHERE id = :id AND status IN ('pending','confirmed')")->execute([
            'reason' => Security::cleanText(($request['reason'] ?? 'طلب إلغاء') . ' — تنفيذ طلب ' . $request['request_number'], 500),
            'refund' => number_format($refundAmount, 2, '.', ''),
            'id' => $bookingId,
        ]);
        $pdo->prepare("UPDATE tickets SET status = 'void' WHERE booking_id = :booking_id AND status = 'active'")->execute(['booking_id' => $bookingId]);
        $agentId = ($request['agent_id'] ?? null) === null ? null : (int) $request['agent_id'];
        if ($agentId !== null) {
            // حجز وكيل: يُعكَس أثر الحجز الأصلي على المحفظة (خصم الحجز + عمولة الوكيل) بحركات عكسية
            // مرتبطة بالأصلية، بدل إضافة مبلغ استرداد نظري وترك العمولة الأصلية دون عكس.
            $movements = $pdo->prepare("SELECT id FROM agent_wallet_transactions WHERE booking_id = :booking_id AND reversal_of_transaction_id IS NULL AND transaction_type IN ('booking','credit_usage','deduction','refund','settlement','commission') ORDER BY id");
            $movements->execute(['booking_id' => $bookingId]);
            foreach ($movements->fetchAll() as $movement) {
                $this->bookingService->reverseAgentWalletTransaction($pdo, (int) $movement['id'], 'عكس حركة إلغاء الطلب ' . $request['request_number'], $actorId);
            }
            // الغرامة تُعالج مستقلة عن العمولة (تُحتجز من محفظة الوكيل) لتفادي احتسابها مرتين.
            if ($effectivePenalty > 0) {
                $this->bookingService->settleAgentWallet($pdo, $bookingId, $effectivePenalty, 'debit', 'غرامة إلغاء الطلب ' . $request['request_number'], $actorId);
            }
        } elseif ($refundAmount > 0) {
            $payment = $this->oneOn($pdo, "SELECT id, currency_id FROM payments WHERE booking_id = :booking_id AND status IN ('completed','pending') ORDER BY id DESC LIMIT 1", ['booking_id' => $bookingId]);
            if ($payment !== null) {
                $pdo->prepare('INSERT INTO refunds (payment_id, currency_id, amount, reason_ar, approved_by_user_id) VALUES (:payment_id, :currency_id, :amount, :reason, :approved_by)')->execute([
                    'payment_id' => (int) $payment['id'],
                    'currency_id' => (int) ($request['currency_id'] ?? $payment['currency_id']),
                    'amount' => number_format($refundAmount, 2, '.', ''),
                    'reason' => Security::cleanText('استرداد بعد تنفيذ طلب إلغاء ' . $request['request_number'], 500),
                    'approved_by' => $actorId,
                ]);
                $pdo->prepare("UPDATE payments SET status = 'refunded' WHERE id = :id")->execute(['id' => (int) $payment['id']]);
            }
        }
    }

    /**
     * تطبيق تعديل المقاعد/المسافرين أو تغيير المسار/التأجيل على الحجز.
     *
     * @param array<string, mixed> $request
     * @param array<string, mixed> $changes
     */
    private function executeChange(PDO $pdo, array $request, array $changes, int $actorId): void
    {
        $bookingId = (int) $request['booking_id'];
        $type = (string) $request['request_type'];
        $tripId = $request['trip_id'] === null ? 0 : (int) $request['trip_id'];
        $newTripId = $request['new_trip_id'] === null ? 0 : (int) $request['new_trip_id'];
        $newSegmentId = $request['new_segment_id'] === null ? 0 : (int) $request['new_segment_id'];
        $seatCodes = $this->extractSeatCodes($changes);

        // تغيير المسار أو تعديل الوقت أو التأجيل: نقل الحجز لرحلة/مقطع بديل عبر خدمة الحجوزات.
        if (in_array($type, ['route_change', 'time_change', 'reschedule'], true) && $newTripId > 0 && $newSegmentId > 0) {
            // مفتاح idempotency مشتق من معرّف طلب التعديل، فلا تتكرر تسوية الفرق المالي لو أُعيدت معالجة الطلب.
            $idempotencyKey = 'request:' . (int) ($request['id'] ?? 0);
            $this->bookingService->relocateBooking($pdo, $bookingId, $newTripId, $newSegmentId, $seatCodes, $actorId, $idempotencyKey);
            return;
        }

        // تعديل المقاعد على الرحلة الحالية.
        if ($seatCodes !== []) {
            $context = $this->bookingContext($pdo, $bookingId);
            if ($context !== null) {
                $resolved = $this->resolveSeatCodes($pdo, (int) $context['trip_id'], (int) $context['bus_id'], $seatCodes, (int) $context['origin_stop_order'], (int) $context['destination_stop_order'], $bookingId);
                $seatRows = $pdo->prepare('SELECT id FROM booking_seats WHERE booking_id = :booking_id ORDER BY id');
                $seatRows->execute(['booking_id' => $bookingId]);
                $rows = $seatRows->fetchAll();
                $seatIds = array_values($resolved);
                if ($seatIds !== [] && count($seatIds) === count($rows)) {
                    $update = $pdo->prepare('UPDATE booking_seats SET bus_seat_id = :bus_seat_id WHERE id = :id');
                    foreach ($rows as $index => $row) {
                        $update->execute(['bus_seat_id' => $seatIds[$index], 'id' => (int) $row['id']]);
                    }
                }
            }
        }
        if (isset($changes['segment_id'])) {
            $segmentId = filter_var($changes['segment_id'], FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
            if ($segmentId !== false) {
                $segment = $this->oneOn(
                    $pdo,
                    'SELECT seg.id, seg.origin_order, seg.destination_order, ost.name_ar AS origin_name, dst.name_ar AS destination_name
                     FROM route_segments seg
                     INNER JOIN route_stops o ON o.id = seg.origin_stop_id INNER JOIN route_stops d ON d.id = seg.destination_stop_id
                     INNER JOIN stations ost ON ost.id = o.station_id INNER JOIN stations dst ON dst.id = d.station_id
                     INNER JOIN trips t ON t.route_id = seg.route_id
                     WHERE seg.id = :segment_id AND seg.is_active = 1 AND t.id = :trip_id LIMIT 1',
                    ['segment_id' => $segmentId, 'trip_id' => $tripId]
                );
                if ($segment === null) {
                    Response::error('المسار المطلوب لا يتبع هذه الرحلة.', 'VALIDATION_ERROR', 422);
                }
                $pdo->prepare('UPDATE booking_segments SET route_segment_id = :segment_id, origin_stop_order = :origin_order, destination_stop_order = :destination_order, origin_name_ar = :origin_name, destination_name_ar = :destination_name WHERE booking_id = :booking_id')->execute([
                    'segment_id' => (int) $segment['id'],
                    'origin_order' => (int) $segment['origin_order'],
                    'destination_order' => (int) $segment['destination_order'],
                    'origin_name' => $segment['origin_name'],
                    'destination_name' => $segment['destination_name'],
                    'booking_id' => $bookingId,
                ]);
            }
        }
        if (isset($changes['passengers']) && is_array($changes['passengers'])) {
            foreach ($changes['passengers'] as $passenger) {
                if (!is_array($passenger) || empty($passenger['booking_passenger_id'])) {
                    continue;
                }
                $bpId = filter_var($passenger['booking_passenger_id'], FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
                if ($bpId === false) {
                    continue;
                }
                $fullName = $this->optionalText($passenger['full_name_ar'] ?? null, 220) ?? '';
                $phone = $this->optionalText($passenger['phone'] ?? null, 32) ?? '';
                if ($fullName === '' && $phone === '') {
                    continue;
                }
                $pdo->prepare(
                    'UPDATE passengers p INNER JOIN booking_passengers bp ON bp.passenger_id = p.id
                     SET p.full_name_ar = COALESCE(NULLIF(:full_name, \'\'), p.full_name_ar), p.phone = COALESCE(NULLIF(:phone, \'\'), p.phone)
                     WHERE bp.id = :bp_id AND bp.booking_id = :booking_id'
                )->execute(['full_name' => $fullName, 'phone' => $phone, 'bp_id' => (int) $bpId, 'booking_id' => $bookingId]);
            }
        }
    }

    /**
     * @param array<string, mixed> $booking
     */
    private function assertBookingScope(array $actor, array $booking): void
    {
        if (!empty($actor['agent_id'])) {
            if ((int) ($booking['agent_id'] ?? 0) !== (int) $actor['agent_id']) {
                Response::error('لا يمكنك تقديم طلب على حجز لا يخصك.', 'FORBIDDEN', 403);
            }
            return;
        }
        TenantScope::assertCompanyAccess($actor, (int) $booking['company_id']);
    }

    /** @param array<string, mixed> $request */
    private function assertRequestScope(array $actor, array $request): void
    {
        if (!empty($actor['agent_id'])) {
            if ((int) ($request['agent_id'] ?? 0) !== (int) $actor['agent_id']) {
                Response::error('لا يمكنك الوصول إلى هذا الطلب.', 'FORBIDDEN', 403);
            }
            return;
        }
        if (TenantScope::isSuperAdmin($actor)) {
            return;
        }
        $scope = TenantScope::companyIdFor($actor);
        if ($scope === null || (int) ($request['company_id'] ?? 0) !== $scope) {
            Response::error('لا يمكنك الوصول إلى هذا الطلب.', 'FORBIDDEN', 403);
        }
    }

    /** @param array<string, mixed> $request */
    private function assertRequestManageScope(array $actor, array $request): void
    {
        if (TenantScope::isSuperAdmin($actor)) {
            return;
        }
        $scope = TenantScope::companyIdFor($actor);
        if ($scope === null || (int) ($request['company_id'] ?? 0) !== $scope) {
            Response::error('لا يمكنك إدارة طلبات شركة أخرى.', 'FORBIDDEN', 403);
        }
    }

    /** @param list<string> $permissions @param array<string, mixed> $actor */
    private function assertPermission(array $actor, array $permissions): void
    {
        if (TenantScope::isSuperAdmin($actor)) {
            return;
        }
        foreach ($permissions as $permission) {
            if (in_array($permission, $actor['permissions'] ?? [], true)) {
                return;
            }
        }
        Response::error('لا تملك الصلاحية المطلوبة لتنفيذ هذه العملية.', 'FORBIDDEN', 403);
    }

    /**
     * يحتسب الرسوم والفرق المالي:
     * - cancel: رسم إلغاء (شرائح زمنية أو نسبة/مبلغ) و مبلغ الاسترداد.
     * - modify/route_change/reschedule: رسم التعديل + فرق السعر (إضافي أو قابل للاسترداد).
     * - no_show: غرامة عدم الحضور مع النسبة غير المستردة.
     * - refund: رسوم الاسترداد.
     *
     * القاعدة الموحّدة للحدود: «الشريحة» تُطبَّق عند hours_from <= الساعات المتبقية < hours_to،
     * والفترة المجانية تُطبَّق عند الساعات المتبقية >= المدة المجانية (الحد الأدنى شامل).
     *
     * @param array<string, mixed> $policy
     * @return array{penalty: float, refund: float, extra: float, refundable: float, tier_id: int|null, tier_label: string|null, remaining_hours: float|null, method: string}
     */
    private function computePenalty(string $type, float $ticketAmount, array $policy, float $priceDifference = 0.0, ?float $remainingHours = null, float $commissionDue = 0.0): array
    {
        $result = ['penalty' => 0.0, 'refund' => 0.0, 'extra' => 0.0, 'refundable' => 0.0, 'tier_id' => null, 'tier_label' => null, 'remaining_hours' => $remainingHours, 'method' => 'legacy'];
        $hours = $remainingHours ?? 0.0;

        if ($type === 'cancel') {
            $freeHours = self::freePeriodHours($policy);
            $tier = null;
            if ($freeHours !== null && $hours >= $freeHours) {
                // داخل الفترة المجانية للإلغاء (الحد الأدنى للساعات المتبقية شامل).
                $penalty = 0.0;
                $method = 'free_period';
            } else {
                $tier = $this->pickTier($policy['tiers'] ?? [], 'cancel', $hours);
                if ($tier !== null) {
                    [$penalty, $method] = $this->tierPenalty($tier, $ticketAmount);
                    $result['tier_id'] = (int) $tier['id'];
                    $result['tier_label'] = $this->tierLabel($tier);
                } else {
                    // الرجوع للسلوك القديم: نسبة/مبلغ ثابت حسب طريقة الاحتساب المختارة.
                    $methodChoice = (string) ($policy['cancel_calc_method'] ?? 'both');
                    $percentPart = $methodChoice === 'fixed' ? 0.0 : $ticketAmount * ((float) $policy['cancellation_fee_percent'] / 100);
                    $fixedPart = $methodChoice === 'percent' ? 0.0 : (float) $policy['cancellation_fee_fixed'];
                    $penalty = $percentPart + $fixedPart;
                    $method = 'legacy_' . $methodChoice;
                }
            }
            $result['penalty'] = self::clampPenalty($penalty, $ticketAmount, $policy);
            $result['refund'] = round(max(0.0, $ticketAmount - $result['penalty']), 2);
            $result['method'] = $method;
            return $result;
        }

        if ($type === 'no_show') {
            [$penalty, $method] = $this->noShowPenalty($ticketAmount, $policy, $hours);
            $result['penalty'] = self::clampPenalty($penalty, $ticketAmount, $policy);
            $result['refund'] = round(max(0.0, $ticketAmount - $result['penalty']), 2);
            $result['method'] = $method;
            return $result;
        }

        if ($type === 'refund') {
            $penalty = (float) ($policy['refund_fee_fixed'] ?? 0) + $ticketAmount * ((float) ($policy['refund_fee_percent'] ?? 0) / 100);
            $penalty = self::clampRefundFee($penalty, $policy);
            $result['penalty'] = $penalty;
            $result['refund'] = round(max(0.0, $ticketAmount - $penalty), 2);
            $result['method'] = 'refund';
            return $result;
        }

        // تعديل / تغيير مسار / تعديل وقت / تأجيل: الشريحة أولًا ثم الحقول القديمة.
        $tierType = $type;
        $tier = $this->pickTier($policy['tiers'] ?? [], $tierType, $hours);
        if ($tier !== null) {
            [$penalty, $method] = $this->tierPenalty($tier, $ticketAmount);
            $result['tier_id'] = (int) $tier['id'];
            $result['tier_label'] = $this->tierLabel($tier);
        } elseif ($type === 'route_change') {
            $penalty = (float) $policy['route_change_fee_amount'];
            $method = 'legacy';
        } elseif (in_array($type, ['reschedule', 'time_change'], true)) {
            $penalty = (float) $policy['reschedule_fee_amount'];
            $method = 'legacy';
        } else {
            $penalty = (float) $policy['modification_fee_amount'];
            $method = 'legacy';
        }
        $result['penalty'] = self::clampPenalty($penalty, $ticketAmount, $policy);
        // فرق سعر التذكرة منفصل عن الغرامة، ويُجمعان فقط في المبلغ الإضافي الواحد مع توضيح المكونات.
        $result['extra'] = round(max(0.0, $priceDifference + $result['penalty']), 2);
        $result['refundable'] = round(max(0.0, -$priceDifference), 2);
        $result['method'] = $method;
        return $result;
    }

    /**
     * حساب غرامة عدم الحضور: نسبة/مبلغ ثابت + نسبة غير مستردة إضافية.
     *
     * @param array<string, mixed> $policy
     * @return array{0: float, 1: string}
     */
    private function noShowPenalty(float $ticketAmount, array $policy, float $hours): array
    {
        $tier = $this->pickTier($policy['tiers'] ?? [], 'no_show', $hours);
        if ($tier !== null) {
            return $this->tierPenalty($tier, $ticketAmount);
        }
        $penalty = (float) ($policy['no_show_fee_fixed'] ?? 0) + $ticketAmount * ((float) ($policy['no_show_fee_percent'] ?? 0) / 100);
        $nonRefundable = $ticketAmount * ((float) ($policy['no_show_non_refundable_percent'] ?? 0) / 100);
        return [max($penalty, $nonRefundable), 'no_show'];
    }

    /**
     * يحوّل شريحة إلى مبلغ غرامة ويعيد طريقة الاحتساب.
     *
     * @param array<string, mixed> $tier
     * @return array{0: float, 1: string}
     */
    private function tierPenalty(array $tier, float $ticketAmount): array
    {
        $isFree = (int) ($tier['is_free'] ?? 0) === 1 || (string) ($tier['calc_method'] ?? '') === 'free';
        if ($isFree) {
            return [0.0, 'tier_free'];
        }
        if ((string) $tier['calc_method'] === 'fixed') {
            return [(float) $tier['fee_fixed'], 'tier_fixed'];
        }
        return [$ticketAmount * ((float) $tier['fee_percent'] / 100), 'tier_percent'];
    }

    /**
     * يختار الشريحة المطابقة للنوع والساعات المتبقية (hours_from شامل و hours_to غير شامل).
     *
     * @param list<array<string, mixed>> $tiers
     * @return array<string, mixed>|null
     */
    private function pickTier(array $tiers, string $type, float $hours): ?array
    {
        foreach ($tiers as $tier) {
            if ((string) ($tier['request_type'] ?? '') !== $type || (int) ($tier['is_active'] ?? 1) !== 1) {
                continue;
            }
            $from = (float) ($tier['hours_from'] ?? 0);
            $to = ($tier['hours_to'] ?? null) === null || $tier['hours_to'] === '' ? null : (float) $tier['hours_to'];
            if ($hours >= $from && ($to === null || $hours < $to)) {
                return $tier;
            }
        }
        return null;
    }

    /** وصف عربي مختصر للشريحة يُخزَّن مع الطلب للعرض والتتبع. */
    private function tierLabel(array $tier): string
    {
        $from = (float) ($tier['hours_from'] ?? 0);
        $to = ($tier['hours_to'] ?? null) === null || $tier['hours_to'] === '' ? null : (float) $tier['hours_to'];
        $range = $to === null ? "أكثر من {$from} ساعة" : "من {$from} إلى أقل من {$to} ساعة";
        $isFree = (int) ($tier['is_free'] ?? 0) === 1 || (string) ($tier['calc_method'] ?? '') === 'free';
        if ($isFree) {
            $desc = 'إلغاء مجاني';
        } elseif ((string) $tier['calc_method'] === 'fixed') {
            $desc = 'مبلغ ثابت ' . (float) $tier['fee_fixed'];
        } else {
            $desc = 'نسبة ' . (float) $tier['fee_percent'] . '%';
        }
        return Security::cleanText("{$range} ({$desc})", 191);
    }

    /** المدة المجانية بالساعات (يدعم الوحدة أيام) أو null عند عدم وجود فترة مجانية. */
    private static function freePeriodHours(array $policy): ?float
    {
        $value = (float) ($policy['free_period_hours'] ?? 0);
        if ($value <= 0) {
            return null;
        }
        return (string) ($policy['free_period_unit'] ?? 'hours') === 'days' ? $value * 24.0 : $value;
    }

    /** يقيّد الغرامة بين الحد الأدنى/الأعلى وبسقف قيمة التذكرة. */
    private static function clampPenalty(float $penalty, float $ticketAmount, array $policy): float
    {
        $penalty = max(0.0, round($penalty, 2));
        $min = (float) ($policy['min_penalty'] ?? 0);
        if ($min > 0) {
            $penalty = max($penalty, round($min, 2));
        }
        $max = $policy['max_penalty'] ?? null;
        if ($max !== null && $max !== '' && (float) $max > 0) {
            $penalty = min($penalty, round((float) $max, 2));
        }
        if ($ticketAmount > 0) {
            $penalty = min($penalty, round($ticketAmount, 2));
        }
        return max(0.0, round($penalty, 2));
    }

    /** يقيّد رسوم الاسترداد بين refund_min_fee و refund_max_fee. */
    private static function clampRefundFee(float $fee, array $policy): float
    {
        $fee = max(0.0, round($fee, 2));
        $min = (float) ($policy['refund_min_fee'] ?? 0);
        if ($min > 0) {
            $fee = max($fee, round($min, 2));
        }
        $max = $policy['refund_max_fee'] ?? null;
        if ($max !== null && $max !== '' && (float) $max > 0) {
            $fee = min($fee, round((float) $max, 2));
        }
        return max(0.0, round($fee, 2));
    }

    /** عدد المسافرين في الحجز (1 على الأقل لتفادي القسمة على صفر). */
    private function passengerCount(PDO $pdo, int $bookingId): int
    {
        $statement = $pdo->prepare('SELECT COUNT(*) FROM booking_passengers WHERE booking_id = :booking_id');
        $statement->execute(['booking_id' => $bookingId]);
        $count = (int) $statement->fetchColumn();
        return $count > 0 ? $count : 1;
    }

    /**
     * سعر المقطع في رحلة معيّنة للسفر (سعر العميل/تكلفة الشركة) مع بيانات المركبة والمقطع.
     *
     * @return array<string, mixed>|null
     */
    private function tripSegmentPrice(PDO $pdo, int $tripId, int $segmentId): ?array
    {
        return $this->oneOn(
            $pdo,
            "SELECT t.id AS trip_id, t.bus_id, t.company_id, t.route_id, tsp.currency_id,
                    rs.id AS segment_id, rs.origin_order, rs.destination_order,
                    tsp.amount, tsp.company_amount
             FROM trips t
             INNER JOIN route_segments rs ON rs.id = :segment_id AND rs.route_id = t.route_id AND rs.is_active = 1
             INNER JOIN trip_segment_prices tsp ON tsp.trip_id = t.id AND tsp.route_segment_id = rs.id
             WHERE t.id = :trip_id AND t.status = 'open' AND t.departure_at > NOW() LIMIT 1",
            ['segment_id' => $segmentId, 'trip_id' => $tripId]
        );
    }

    /**
     * سياق الحجز الحالي: الرحلة والمركبة والمقطع ونطاق الركوب.
     *
     * @return array<string, mixed>|null
     */
    private function bookingContext(PDO $pdo, int $bookingId): ?array
    {
        return $this->oneOn(
            $pdo,
            'SELECT b.trip_id, seg.route_segment_id AS segment_id, t.bus_id, seg.origin_stop_order, seg.destination_stop_order
             FROM bookings b
             INNER JOIN trips t ON t.id = b.trip_id
             INNER JOIN booking_segments seg ON seg.booking_id = b.id
             WHERE b.id = :booking_id ORDER BY seg.id LIMIT 1',
            ['booking_id' => $bookingId]
        );
    }

    /**
     * يتحقّق من توفّر أكواد المقاعد في رحلة/مركبة معيّنة ضمن نطاق المقطع، ويعيد معرّفاتها.
     *
     * @param list<string> $seatCodes
     * @return array<string, int> معرّفات المقاعد مفهرسة بكود المقعد
     */
    private function resolveSeatCodes(PDO $pdo, int $tripId, int $busId, array $seatCodes, int $originOrder, int $destinationOrder, ?int $excludeBookingId = null): array
    {
        $resolved = [];
        $seen = [];
        foreach ($seatCodes as $code) {
            $code = Security::cleanText((string) $code, 16);
            if ($code === '') {
                continue;
            }
            if (isset($seen[$code])) {
                Response::error('لا يمكن اختيار المقعد نفسه أكثر من مرة.', 'VALIDATION_ERROR', 422);
            }
            $seen[$code] = true;
            $seatRow = $this->oneOn(
                $pdo,
                'SELECT bs.id FROM trip_seat_inventory inventory INNER JOIN bus_seats bs ON bs.id = inventory.bus_seat_id
                 WHERE inventory.trip_id = :trip_id AND bs.bus_id = :bus_id AND bs.seat_code = :seat_code AND bs.is_active = 1 AND inventory.is_available = 1 FOR UPDATE',
                ['trip_id' => $tripId, 'bus_id' => $busId, 'seat_code' => $code]
            );
            if ($seatRow === null) {
                Response::error("المقعد {$code} غير متاح.", 'SEAT_NOT_AVAILABLE', 409);
            }
            $params = ['trip_id' => $tripId, 'seat_id' => (int) $seatRow['id'], 'destination_order' => $destinationOrder, 'origin_order' => $originOrder];
            $excludeSql = '';
            if ($excludeBookingId !== null) {
                $excludeSql = ' AND b.id <> :exclude_booking ';
                $params['exclude_booking'] = $excludeBookingId;
            }
            $conflict = $this->oneOn(
                $pdo,
                "SELECT booking_seats.id FROM booking_seats
                 INNER JOIN bookings b ON b.id = booking_seats.booking_id
                 INNER JOIN booking_segments bs ON bs.booking_id = b.id
                 WHERE b.trip_id = :trip_id AND booking_seats.bus_seat_id = :seat_id AND b.status IN ('pending','confirmed') {$excludeSql}
                   AND bs.origin_stop_order < :destination_order AND bs.destination_stop_order > :origin_order
                 LIMIT 1 FOR UPDATE",
                $params
            );
            if ($conflict !== null) {
                Response::error("المقعد {$code} محجوز في جزء متداخل من الرحلة.", 'SEAT_CONFLICT', 409);
            }
            $resolved[$code] = (int) $seatRow['id'];
        }
        return $resolved;
    }

    /**
     * يستخرج أكواد المقاعد من حمولة التغييرات (تدعم ["A1"] أو [{"seat_code":"A1"}]).
     *
     * @param array<string, mixed> $changes
     * @return list<string>
     */
    private function extractSeatCodes(array $changes): array
    {
        if (!is_array($changes['seats'] ?? null)) {
            return [];
        }
        $codes = [];
        foreach ($changes['seats'] as $seat) {
            $code = is_array($seat) ? ($seat['seat_code'] ?? '') : $seat;
            $code = Security::cleanText((string) $code, 16);
            if ($code !== '') {
                $codes[] = $code;
            }
        }
        return $codes;
    }

    private function ticketAmount(PDO $pdo, int $bookingId, float $fallback): float
    {
        // مبلغ الحجز المعتمد = الإجمالي المدفوع فعليًا على مستوى الحجز (لا مجموع قيم التذاكر)،
        // لتفادي تضخّم الحجوزات القديمة التي كررت الإجمالي في كل تذكرة.
        $row = $this->oneOn($pdo, 'SELECT total_amount FROM bookings WHERE id = :booking_id', ['booking_id' => $bookingId]);
        $value = $row === null ? 0.0 : (float) $row['total_amount'];
        return round($value > 0 ? $value : $fallback, 2);
    }

    /**
     * @param array<string, mixed> $booking
     */
    private function bookingSummary(PDO $pdo, array $booking): string
    {
        $summary = $this->oneOn($pdo, 'SELECT origin_name_ar, destination_name_ar FROM booking_segments WHERE booking_id = :booking_id ORDER BY id LIMIT 1', ['booking_id' => (int) $booking['id']]);
        $route = $summary === null ? '' : ($summary['origin_name_ar'] . ' ← ' . $summary['destination_name_ar']);
        $departure = date('Y-m-d H:i', strtotime((string) $booking['departure_at']));
        return Security::cleanText(trim("حجز {$booking['booking_number']} | {$route} | {$departure}"), 600);
    }

    /**
     * @param array<string, mixed> $request
     */
    private function notifyRequester(PDO $pdo, array $request, string $status, ?string $reason): void
    {
        $label = ['under_review' => 'قيد الدراسة', 'approved' => 'مقبول', 'rejected' => 'مرفوض', 'executed' => 'منفّذ'][$status] ?? $status;
        $title = "تحديث طلب {$request['request_number']}";
        $body = "حالة الطلب الآن: {$label}." . ($reason !== null && $reason !== '' ? " السبب: {$reason}" : '');
        $this->notifications->send((int) $request['requested_by_user_id'], $request['company_id'] === null ? null : (int) $request['company_id'], 'booking_request_' . $status, $title, $body, 'booking_request', (int) $request['id']);
    }

    private function logAction(PDO $pdo, int $requestId, string $action, ?string $fromStatus, ?string $toStatus, array $actor, ?string $notes): void
    {
        $pdo->prepare('INSERT INTO booking_request_logs (request_id, action, from_status, to_status, actor_user_id, notes) VALUES (:request_id, :action, :from_status, :to_status, :actor, :notes)')->execute([
            'request_id' => $requestId,
            'action' => $action,
            'from_status' => $fromStatus,
            'to_status' => $toStatus,
            'actor' => $actor['id'] === null ? null : (int) $actor['id'],
            'notes' => $notes,
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function requestRow(PDO $pdo, int $requestId, bool $forUpdate = false): array
    {
        $sql = 'SELECT br.*, b.booking_number, b.status AS booking_status, b.currency_id AS booking_currency_id, rc.code AS currency_code, rc.symbol_ar AS currency_symbol FROM booking_requests br INNER JOIN bookings b ON b.id = br.booking_id LEFT JOIN currencies rc ON rc.id = br.currency_id WHERE br.id = :id LIMIT 1' . ($forUpdate ? ' FOR UPDATE' : '');
        $row = $this->oneOn($pdo, $sql, ['id' => $requestId]);
        if ($row === null) {
            Response::error('الطلب غير موجود.', 'NOT_FOUND', 404);
        }
        return $row;
    }

    /**
     * @return array<string, mixed>
     */
    private function requestDetails(PDO $pdo, int $requestId): array
    {
        $request = $this->requestRow($pdo, $requestId);
        $request['requested_changes'] = json_decode((string) ($request['requested_changes_json'] ?? '{}'), true) ?: [];
        $request['fee_snapshot'] = json_decode((string) ($request['fee_snapshot_json'] ?? '{}'), true) ?: [];
        if (!empty($request['new_trip_id'])) {
            $newTrip = $this->oneOn(
                $pdo,
                'SELECT t.trip_number, t.departure_at, ost.name_ar AS origin_name, dst.name_ar AS destination_name
                 FROM trips t
                 LEFT JOIN route_segments seg ON seg.id = :segment_id
                 LEFT JOIN route_stops o ON o.id = seg.origin_stop_id
                 LEFT JOIN route_stops d ON d.id = seg.destination_stop_id
                 LEFT JOIN stations ost ON ost.id = o.station_id
                 LEFT JOIN stations dst ON dst.id = d.station_id
                 WHERE t.id = :trip_id LIMIT 1',
                ['segment_id' => (int) ($request['new_segment_id'] ?? 0), 'trip_id' => (int) $request['new_trip_id']]
            );
            if ($newTrip !== null) {
                $request['new_trip'] = $newTrip;
            }
        }
        // تفاصيل الجهة المالكة للحجز والجهة الجديدة (عند تغيّر الشركة) مع العمولة المسجلة على الحجز.
        $bookingId = (int) $request['booking_id'];
        $segment = $this->oneOn($pdo, 'SELECT origin_name_ar, destination_name_ar FROM booking_segments WHERE booking_id = :booking_id ORDER BY id LIMIT 1', ['booking_id' => $bookingId]);
        if (!empty($request['trip_id'])) {
            $oldTrip = $this->oneOn($pdo, 'SELECT t.trip_number, t.departure_at, t.company_id FROM trips t WHERE t.id = :id LIMIT 1', ['id' => (int) $request['trip_id']]);
            if ($oldTrip !== null) {
                $oldTrip['origin_name'] = $segment['origin_name_ar'] ?? null;
                $oldTrip['destination_name'] = $segment['destination_name_ar'] ?? null;
                $request['trip'] = $oldTrip;
            }
        }
        $companyId = (int) ($request['company_id'] ?? 0);
        $request['company'] = $companyId > 0 ? $this->oneOn($pdo, 'SELECT id, trade_name, logo_path FROM companies WHERE id = :id LIMIT 1', ['id' => $companyId]) : null;
        $request['new_company'] = null;
        if (!empty($request['new_trip_id'])) {
            $newTripCompany = $this->oneOn($pdo, 'SELECT company_id FROM trips WHERE id = :id LIMIT 1', ['id' => (int) $request['new_trip_id']]);
            if ($newTripCompany !== null) {
                $request['new_company'] = $this->oneOn($pdo, 'SELECT id, trade_name, logo_path FROM companies WHERE id = :id LIMIT 1', ['id' => (int) $newTripCompany['company_id']]);
            }
        }
        $request['commission'] = $this->oneOn($pdo, 'SELECT ac.amount, ac.commission_type, ac.rate_value, ac.status, c.symbol_ar AS currency_symbol, c.code AS currency_code FROM agent_commissions ac INNER JOIN currencies c ON c.id = ac.currency_id WHERE ac.booking_id = :booking_id LIMIT 1', ['booking_id' => $bookingId]);
        $logs = $pdo->prepare('SELECT l.id, l.action, l.from_status, l.to_status, l.notes, l.created_at, u.full_name AS actor_name FROM booking_request_logs l LEFT JOIN users u ON u.id = l.actor_user_id WHERE l.request_id = :request_id ORDER BY l.created_at ASC, l.id ASC');
        $logs->execute(['request_id' => $requestId]);
        $request['logs'] = $logs->fetchAll();
        return $request;
    }

    private function newRequestNumber(PDO $pdo): string
    {
        do {
            $number = 'RQ-' . date('ymd') . '-' . strtoupper(bin2hex(random_bytes(3)));
            $exists = $pdo->prepare('SELECT id FROM booking_requests WHERE request_number = :number LIMIT 1');
            $exists->execute(['number' => $number]);
        } while ($exists->fetchColumn() !== false);
        return $number;
    }

    /**
     * يتحقق من قيم السياسة ويعيد مصفوفة (عمود => قيمة) جاهزة للإدراج/التحديث.
     * كل حقل غير مُرسل في المدخل يحافظ على قيمته الحالية من $current بدل تصفيره.
     *
     * @param array<string, mixed> $input
     * @param array<string, mixed> $current
     * @return array<string, mixed>
     */
    private function validatedPolicy(array $input, array $current = []): array
    {
        $raw = static fn (string $key): mixed => array_key_exists($key, $input) ? $input[$key] : ($current[$key] ?? null);
        $float = function (string $key, float $default = 0.0) use ($raw): float {
            $value = filter_var($raw($key) ?? $default, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            if ($value === false) {
                Response::error('قيمة رقمية غير صحيحة في السياسة.', 'VALIDATION_ERROR', 422);
            }
            return (float) $value;
        };
        $floatOrNull = function (string $key) use ($raw): ?float {
            $value = $raw($key);
            if ($value === null || $value === '') {
                return null;
            }
            $parsed = filter_var($value, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
            if ($parsed === false) {
                Response::error('قيمة رقمية غير صحيحة في السياسة.', 'VALIDATION_ERROR', 422);
            }
            return (float) $parsed;
        };
        $int = function (string $key, int $max = 100000, int $default = 0) use ($raw): int {
            $value = filter_var($raw($key) ?? $default, FILTER_VALIDATE_INT, ['options' => ['min_range' => 0, 'max_range' => $max]]);
            return $value === false ? $default : (int) $value;
        };
        $intOrNull = function (string $key) use ($raw): ?int {
            $value = $raw($key);
            if ($value === null || $value === '') {
                return null;
            }
            $parsed = filter_var($value, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
            return $parsed === false ? null : (int) $parsed;
        };
        $boolInt = function (string $key, int $default = 1) use ($raw): int {
            $value = $raw($key);
            if ($value === null) {
                return $default;
            }
            return (int) (bool) $value;
        };
        $text = function (string $key, int $max) use ($raw): ?string {
            return $this->optionalText($raw($key), $max);
        };
        $choice = function (string $key, array $allowed, string $default) use ($raw): string {
            $value = (string) ($raw($key) ?? $default);
            return in_array($value, $allowed, true) ? $value : $default;
        };
        $date = function (string $key) use ($raw): ?string {
            $value = trim((string) ($raw($key) ?? ''));
            if ($value === '') {
                return null;
            }
            $timestamp = strtotime($value);
            return $timestamp === false ? null : date('Y-m-d H:i:s', $timestamp);
        };

        if ($float('cancellation_fee_percent') > 100) {
            Response::error('قيم الرسوم غير صحيحة (النسبة بين 0 و100).', 'VALIDATION_ERROR', 422);
        }
        $maxPenalty = $floatOrNull('max_penalty');
        $refundMax = $floatOrNull('refund_max_fee');
        return [
            'cancellation_fee_percent' => number_format($float('cancellation_fee_percent'), 3, '.', ''),
            'cancellation_fee_fixed' => number_format($float('cancellation_fee_fixed'), 2, '.', ''),
            'modification_fee_amount' => number_format($float('modification_fee_amount'), 2, '.', ''),
            'route_change_fee_amount' => number_format($float('route_change_fee_amount'), 2, '.', ''),
            'reschedule_fee_amount' => number_format($float('reschedule_fee_amount'), 2, '.', ''),
            'allow_cancel' => $boolInt('allow_cancel'),
            'allow_modify' => $boolInt('allow_modify'),
            'allow_route_change' => $boolInt('allow_route_change'),
            'allow_reschedule' => $boolInt('allow_reschedule'),
            'cancel_min_hours_before' => $int('cancel_min_hours_before', 720),
            'modify_min_hours_before' => $int('modify_min_hours_before', 720),
            'reschedule_min_hours_before' => $int('reschedule_min_hours_before', 720),
            'terms_ar' => $text('terms_ar', 1200),
            // السياسة العامة.
            'policy_name' => $text('policy_name', 191),
            'policy_description' => $text('policy_description', 1000),
            'is_active' => $boolInt('is_active'),
            'effective_from' => $date('effective_from'),
            'effective_to' => $date('effective_to'),
            'currency_id' => $intOrNull('currency_id'),
            'min_penalty' => number_format($float('min_penalty'), 2, '.', ''),
            'max_penalty' => $maxPenalty === null ? null : number_format($maxPenalty, 2, '.', ''),
            'requires_approval' => $boolInt('requires_approval', 0),
            'notes_ar' => $text('notes_ar', 1000),
            'free_period_hours' => $int('free_period_hours'),
            'free_period_unit' => $choice('free_period_unit', ['hours', 'days'], 'hours'),
            'cancel_calc_method' => $choice('cancel_calc_method', ['percent', 'fixed', 'both'], 'both'),
            'allow_modify_count' => $int('allow_modify_count', 1000),
            'modify_last_hours_before' => $int('modify_last_hours_before'),
            'route_change_last_hours_before' => $int('route_change_last_hours_before'),
            // سياسة عدم الحضور.
            'no_show_enabled' => $boolInt('no_show_enabled', 0),
            'no_show_fee_percent' => number_format($float('no_show_fee_percent'), 3, '.', ''),
            'no_show_fee_fixed' => number_format($float('no_show_fee_fixed'), 2, '.', ''),
            'no_show_non_refundable_percent' => number_format($float('no_show_non_refundable_percent'), 3, '.', ''),
            'no_show_requires_approval' => $boolInt('no_show_requires_approval', 0),
            // سياسة الاسترداد.
            'refund_enabled' => $boolInt('refund_enabled', 0),
            'refund_period_hours' => $int('refund_period_hours'),
            'refund_fee_percent' => number_format($float('refund_fee_percent'), 3, '.', ''),
            'refund_fee_fixed' => number_format($float('refund_fee_fixed'), 2, '.', ''),
            'refund_min_fee' => number_format($float('refund_min_fee'), 2, '.', ''),
            'refund_max_fee' => $refundMax === null ? null : number_format($refundMax, 2, '.', ''),
            'refund_requires_approval' => $boolInt('refund_requires_approval', 0),
            'refund_method' => $text('refund_method', 191),
            'refund_processing_days' => $int('refund_processing_days', 365),
        ];
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    private static function normalizePolicyRow(array $row, ?int $companyId): array
    {
        return [
            'company_id' => $companyId,
            'cancellation_fee_percent' => (float) ($row['cancellation_fee_percent'] ?? 0),
            'cancellation_fee_fixed' => (float) ($row['cancellation_fee_fixed'] ?? 0),
            'modification_fee_amount' => (float) ($row['modification_fee_amount'] ?? 0),
            'route_change_fee_amount' => (float) ($row['route_change_fee_amount'] ?? 0),
            'reschedule_fee_amount' => (float) ($row['reschedule_fee_amount'] ?? 0),
            'allow_cancel' => (int) ($row['allow_cancel'] ?? 1),
            'allow_modify' => (int) ($row['allow_modify'] ?? 1),
            'allow_route_change' => (int) ($row['allow_route_change'] ?? 1),
            'allow_reschedule' => (int) ($row['allow_reschedule'] ?? 1),
            'cancel_min_hours_before' => (int) ($row['cancel_min_hours_before'] ?? 0),
            'modify_min_hours_before' => (int) ($row['modify_min_hours_before'] ?? 0),
            'reschedule_min_hours_before' => (int) ($row['reschedule_min_hours_before'] ?? 0),
            'terms_ar' => $row['terms_ar'] ?? null,
            // حقول السياسة الموسّعة (عامة + إلغاء + تعديل + مسار + عدم حضور + استرداد).
            'policy_name' => $row['policy_name'] ?? null,
            'policy_description' => $row['policy_description'] ?? null,
            'is_active' => (int) ($row['is_active'] ?? 1),
            'effective_from' => $row['effective_from'] ?? null,
            'effective_to' => $row['effective_to'] ?? null,
            'currency_id' => ($row['currency_id'] ?? null) === null ? null : (int) $row['currency_id'],
            'min_penalty' => (float) ($row['min_penalty'] ?? 0),
            'max_penalty' => ($row['max_penalty'] ?? null) === null ? null : (float) $row['max_penalty'],
            'requires_approval' => (int) ($row['requires_approval'] ?? 0),
            'notes_ar' => $row['notes_ar'] ?? null,
            'free_period_hours' => (int) ($row['free_period_hours'] ?? 0),
            'free_period_unit' => (string) ($row['free_period_unit'] ?? 'hours'),
            'cancel_calc_method' => (string) ($row['cancel_calc_method'] ?? 'both'),
            'allow_modify_count' => (int) ($row['allow_modify_count'] ?? 0),
            'modify_last_hours_before' => (int) ($row['modify_last_hours_before'] ?? 0),
            'route_change_last_hours_before' => (int) ($row['route_change_last_hours_before'] ?? 0),
            'no_show_enabled' => (int) ($row['no_show_enabled'] ?? 0),
            'no_show_fee_percent' => (float) ($row['no_show_fee_percent'] ?? 0),
            'no_show_fee_fixed' => (float) ($row['no_show_fee_fixed'] ?? 0),
            'no_show_non_refundable_percent' => (float) ($row['no_show_non_refundable_percent'] ?? 0),
            'no_show_requires_approval' => (int) ($row['no_show_requires_approval'] ?? 0),
            'refund_enabled' => (int) ($row['refund_enabled'] ?? 0),
            'refund_period_hours' => (int) ($row['refund_period_hours'] ?? 0),
            'refund_fee_percent' => (float) ($row['refund_fee_percent'] ?? 0),
            'refund_fee_fixed' => (float) ($row['refund_fee_fixed'] ?? 0),
            'refund_min_fee' => (float) ($row['refund_min_fee'] ?? 0),
            'refund_max_fee' => ($row['refund_max_fee'] ?? null) === null ? null : (float) $row['refund_max_fee'],
            'refund_requires_approval' => (int) ($row['refund_requires_approval'] ?? 0),
            'refund_method' => $row['refund_method'] ?? null,
            'refund_processing_days' => (int) ($row['refund_processing_days'] ?? 0),
        ];
    }

    private function typeLabel(string $type): string
    {
        return ['cancel' => 'إلغاء', 'modify' => 'تعديل', 'route_change' => 'تغيير مسار', 'time_change' => 'تعديل وقت الرحلة', 'reschedule' => 'تأجيل رحلة', 'refund' => 'استرداد مالي', 'no_show' => 'عدم حضور'][$type] ?? $type;
    }

    /**
     * نص اختياري آمن: يعيد null عند الفراغ، ويقصّ الطول الزائد دون رمي استثناء.
     */
    private function optionalText(mixed $value, int $maxLength): ?string
    {
        $text = trim((string) $value);
        $text = preg_replace('/\s+/u', ' ', $text) ?? '';
        if ($text === '') {
            return null;
        }
        return mb_substr($text, 0, $maxLength);
    }

    /** @return array<string, mixed>|null */
    private function one(string $sql, array $params = []): ?array
    {
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }

    /** @return list<array<string, mixed>> */
    private function all(string $sql, array $params = []): array
    {
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        return $statement->fetchAll();
    }

    /** @return array<string, mixed>|null */
    private function oneOn(PDO $pdo, string $sql, array $params = []): ?array
    {
        $statement = $pdo->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }
}

// ترحيل آمن وقت التشغيل: يسمح بنوع الطلب «تعديل وقت الرحلة» ويضمن أعمدة سياسة
// التأجيل وصلاحية تقديم الطلب على التركيبات التي تعتمد على schema.sql دون مشغّل ترحيل.
try {
    $migrator = $GLOBALS['database'] ?? null;
    if ($migrator instanceof Database) {
        // إضافة «time_change» إلى ENUM النوع مرة واحدة عند الحاجة فقط (لا ALTER لكل طلب).
        $columnType = (string) $migrator->pdo()->query("SELECT COLUMN_TYPE FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'booking_requests' AND COLUMN_NAME = 'request_type'")->fetchColumn();
        if ($columnType !== '' && !str_contains($columnType, 'time_change')) {
            $migrator->pdo()->exec("ALTER TABLE booking_requests MODIFY COLUMN request_type ENUM('cancel','modify','route_change','time_change','reschedule') NOT NULL");
        }

        foreach (['platform_fee_policy', 'company_fee_policies'] as $policyTable) {
            $migrator->ensureColumn($policyTable, 'reschedule_fee_amount', "ALTER TABLE {$policyTable} ADD COLUMN reschedule_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0");
            $migrator->ensureColumn($policyTable, 'allow_reschedule', "ALTER TABLE {$policyTable} ADD COLUMN allow_reschedule TINYINT(1) NOT NULL DEFAULT 1");
            $migrator->ensureColumn($policyTable, 'reschedule_min_hours_before', "ALTER TABLE {$policyTable} ADD COLUMN reschedule_min_hours_before INT NOT NULL DEFAULT 0");
        }

        // صلاحية تقديم طلب تعديل الوقت: تُضاف وتُمنح لدور الوكيل مرة واحدة فقط.
        $granted = (int) $migrator->pdo()->query("SELECT COUNT(*) FROM role_permissions rp INNER JOIN permissions p ON p.id = rp.permission_id INNER JOIN roles r ON r.id = rp.role_id WHERE r.code = 'agent' AND p.code = 'request_time_change'")->fetchColumn();
        if ($granted === 0) {
            $migrator->pdo()->exec("INSERT INTO permissions (code, name_ar, module_code) VALUES ('request_time_change', 'تقديم طلب تعديل وقت الرحلة', 'agent_portal') ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code)");
            $migrator->pdo()->exec("INSERT IGNORE INTO role_permissions (role_id, permission_id) SELECT r.id, p.id FROM roles r CROSS JOIN permissions p WHERE r.code = 'agent' AND p.code = 'request_time_change'");
        }
    }
} catch (\Throwable $ignored) {
    // يتعامل النظام مع الأخطاء عبر API عند غياب الجداول أو الصلاحيات.
}

<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;
use RuntimeException;

final class PaymentService
{
    /** @var array<string,mixed> */
    private array $appConfig;
    private InvoiceService $invoices;

    public function __construct(private Database $database, array $appConfig = [])
    {
        $this->appConfig = $appConfig;
        $this->invoices = new InvoiceService($database);
    }

    /** @return array<string,mixed> */
    public function publicOptions(): array
    {
        try {
            $pdo = $this->database->pdo();
            $environment = strtolower((string) ($this->appConfig['environment'] ?? 'production')) === 'production' ? 'live' : 'sandbox';
            $statement = $pdo->prepare("SELECT provider_code, environment, display_name_ar, display_name_en, description, provider_name, payment_type, country_code, icon_url, sort_order, is_enabled, public_key, secret_ciphertext, webhook_secret_ciphertext, webhook_url, min_amount, max_amount, allowed_countries_json, allowed_currencies_json, config_json FROM payment_gateway_settings WHERE is_enabled = 1 AND environment = :environment ORDER BY sort_order, provider_code");
            $statement->execute(['environment' => $environment]);
            $items = $statement->fetchAll();
        } catch (\Throwable) {
            return ['providers' => []];
        }
        $providers = [];
        foreach ($items as $row) {
            if ((string) ($row['provider_code'] ?? '') !== 'moyasar') continue;
            if (!$this->gateway($row)->isConfigured()) continue;
            $config = json_decode((string) ($row['config_json'] ?? ''), true);
            $config = is_array($config) ? $config : [];
            $providers[] = [
                'provider_code' => (string) $row['provider_code'],
                'environment' => (string) $row['environment'],
                'display_name_ar' => (string) $row['display_name_ar'],
                'display_name_en' => (string) ($row['display_name_en'] ?? ''),
                'description' => (string) ($row['description'] ?? ''),
                'provider_name' => (string) ($row['provider_name'] ?? $row['provider_code']),
                'payment_type' => (string) ($row['payment_type'] ?? 'gateway'),
                'country_code' => (string) ($row['country_code'] ?? ''),
                'icon_url' => (string) ($row['icon_url'] ?? ''),
                'sort_order' => (int) ($row['sort_order'] ?? 0),
                'public_key' => (string) ($row['public_key'] ?? ''),
                'methods' => array_values(array_filter(array_map('strval', (array) ($config['methods'] ?? [])))),
            ];
        }
        return ['providers' => $providers];
    }

    /** @return array<string,mixed> */
    public function publicTaxSettings(): array
    {
        try {
            $row = $this->one($this->database->pdo(), 'SELECT vat_enabled, vat_rate, tax_label_ar, invoice_mode, zatca_integration_enabled FROM tax_settings WHERE id = 1 LIMIT 1', []);
        } catch (\Throwable) {
            return ['enabled' => 0, 'rate' => null, 'label_ar' => null, 'invoice_mode' => 'none', 'zatca_integration_enabled' => 0];
        }
        return ['enabled' => (int) ($row['vat_enabled'] ?? 0), 'rate' => $row['vat_rate'] !== null ? (string) $row['vat_rate'] : null, 'label_ar' => $row['tax_label_ar'] !== null ? (string) $row['tax_label_ar'] : null, 'invoice_mode' => (string) ($row['invoice_mode'] ?? 'none'), 'zatca_integration_enabled' => (int) ($row['zatca_integration_enabled'] ?? 0)];
    }

    /** @return array<string,mixed> */
    public function adminTaxSettings(): array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM tax_settings WHERE id = 1 LIMIT 1', []) ?? [];
        return ['vat_enabled' => (int) ($row['vat_enabled'] ?? 0), 'vat_rate' => $row['vat_rate'] !== null ? (string) $row['vat_rate'] : '', 'tax_label_ar' => (string) ($row['tax_label_ar'] ?? ''), 'invoice_mode' => (string) ($row['invoice_mode'] ?? 'none'), 'zatca_integration_enabled' => (int) ($row['zatca_integration_enabled'] ?? 0), 'supplier_snapshot_json' => (string) ($row['supplier_snapshot_json'] ?? '')];
    }

    /** @param array<string,mixed> $actor @param array<string,mixed> $input @return array<string,mixed> */
    public function updateTaxSettings(array $actor, array $input): array
    {
        $enabled = !empty($input['vat_enabled']) ? 1 : 0;
        $rateInput = trim((string) ($input['vat_rate'] ?? ''));
        if ($enabled && ($rateInput === '' || !is_numeric($rateInput) || (float) $rateInput < 0 || (float) $rateInput > 100)) {
            throw new RuntimeException('أدخل نسبة ضريبة صالحة بين 0 و100 أو أبقِ الضريبة معطلة.');
        }
        $rate = $enabled ? number_format((float) $rateInput, 4, '.', '') : null;
        $invoiceMode = strtolower(trim((string) ($input['invoice_mode'] ?? 'none')));
        if (!in_array($invoiceMode, ['none', 'simplified', 'tax'], true)) $invoiceMode = 'none';
        $zatcaEnabled = !empty($input['zatca_integration_enabled']) ? 1 : 0;
        if ($zatcaEnabled) throw new RuntimeException('تكامل ZATCA يبقى مغلقًا حتى اكتمال بيانات المكلف وشهادة/onboarding ومراجعة مختص سعودي.');
        $label = Security::cleanText($input['tax_label_ar'] ?? '', 160) ?: null;
        $supplier = trim((string) ($input['supplier_snapshot_json'] ?? ''));
        if ($supplier !== '') {
            $decoded = json_decode($supplier, true);
            if (!is_array($decoded)) throw new RuntimeException('بيانات المورد يجب أن تكون JSON صالحة.');
            $supplier = json_encode($decoded, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
        } else {
            $supplier = null;
        }
        $stmt = $this->database->pdo()->prepare('UPDATE tax_settings SET vat_enabled = :enabled, vat_rate = :rate, tax_label_ar = :label, invoice_mode = :mode, zatca_integration_enabled = 0, supplier_snapshot_json = :supplier, updated_by_user_id = :user_id WHERE id = 1');
        $stmt->execute(['enabled' => $enabled, 'rate' => $rate, 'label' => $label, 'mode' => $invoiceMode, 'supplier' => $supplier, 'user_id' => (int) $actor['id']]);
        return $this->adminTaxSettings();
    }

    /** @return array<string,mixed> */
    public function adminSettings(): array
    {
        $rows = $this->database->pdo()->query('SELECT id, provider_code, environment, display_name_ar, display_name_en, description, provider_name, payment_type, country_code, icon_url, sort_order, is_enabled, public_key, secret_ciphertext, webhook_secret_ciphertext, webhook_url, merchant_id_ciphertext, client_id_ciphertext, client_secret_ciphertext, min_amount, max_amount, allowed_countries_json, allowed_currencies_json, config_json, updated_at FROM payment_gateway_settings ORDER BY sort_order, provider_code, environment')->fetchAll();
        $items = [];
        foreach ($rows as $row) {
            $config = json_decode((string) ($row['config_json'] ?? ''), true);
            $config = is_array($config) ? $config : [];
            $items[] = [
                'id' => (int) $row['id'],
                'provider_code' => (string) $row['provider_code'],
                'environment' => (string) $row['environment'],
                'display_name_ar' => (string) $row['display_name_ar'],
                'display_name_en' => (string) ($row['display_name_en'] ?? ''),
                'description' => (string) ($row['description'] ?? ''),
                'provider_name' => (string) ($row['provider_name'] ?? $row['provider_code']),
                'payment_type' => (string) ($row['payment_type'] ?? 'gateway'),
                'country_code' => (string) ($row['country_code'] ?? ''),
                'icon_url' => (string) ($row['icon_url'] ?? ''),
                'sort_order' => (int) ($row['sort_order'] ?? 0),
                'is_enabled' => (int) $row['is_enabled'],
                'public_key' => (string) ($row['public_key'] ?? ''),
                'has_secret' => (string) ($row['secret_ciphertext'] ?? '') !== '',
                'secret_masked' => SecretVault::mask(SecretVault::decrypt((string) ($row['secret_ciphertext'] ?? ''))),
                'has_webhook_secret' => (string) ($row['webhook_secret_ciphertext'] ?? '') !== '',
                'webhook_secret_masked' => SecretVault::mask(SecretVault::decrypt((string) ($row['webhook_secret_ciphertext'] ?? ''))),
                'webhook_url' => (string) ($row['webhook_url'] ?? ''),
                'has_merchant_id' => (string) ($row['merchant_id_ciphertext'] ?? '') !== '',
                'merchant_id_masked' => SecretVault::mask(SecretVault::decrypt((string) ($row['merchant_id_ciphertext'] ?? ''))),
                'has_client_id' => (string) ($row['client_id_ciphertext'] ?? '') !== '',
                'client_id_masked' => SecretVault::mask(SecretVault::decrypt((string) ($row['client_id_ciphertext'] ?? ''))),
                'has_client_secret' => (string) ($row['client_secret_ciphertext'] ?? '') !== '',
                'client_secret_masked' => SecretVault::mask(SecretVault::decrypt((string) ($row['client_secret_ciphertext'] ?? ''))),
                'min_amount' => $row['min_amount'] !== null ? (string) $row['min_amount'] : '',
                'max_amount' => $row['max_amount'] !== null ? (string) $row['max_amount'] : '',
                'allowed_countries' => $this->jsonList($row['allowed_countries_json'] ?? null),
                'allowed_currencies' => $this->jsonList($row['allowed_currencies_json'] ?? null),
                'base_url' => (string) ($config['base_url'] ?? 'https://api.moyasar.com/v1'),
                'methods' => array_values(array_filter(array_map('strval', (array) ($config['methods'] ?? [])))),
                'updated_at' => (string) $row['updated_at'],
            ];
        }
        return ['items' => $items, 'secret_storage_configured' => SecretVault::isConfigured()];
    }

    /** @param array<string,mixed> $actor @param array<string,mixed> $input @return array<string,mixed> */
    public function updateSettings(array $actor, array $input): array
    {
        $provider = strtolower(trim((string) ($input['provider_code'] ?? 'moyasar')));
        $environment = strtolower(trim((string) ($input['environment'] ?? 'sandbox')));
        if (!preg_match('/^[a-z0-9_-]{2,64}$/', $provider) || !in_array($environment, ['sandbox', 'live'], true)) {
            throw new RuntimeException('مزود الدفع أو البيئة غير مدعومين.');
        }
        $name = Security::cleanText($input['display_name_ar'] ?? 'Moyasar', 160) ?: 'Moyasar';
        $nameEn = Security::cleanText($input['display_name_en'] ?? '', 160) ?: null;
        $descriptionInput = trim((string) ($input['description'] ?? ''));
        $description = $descriptionInput !== '' ? Security::cleanText($descriptionInput, 1000) : null;
        $providerName = Security::cleanText($input['provider_name'] ?? $provider, 160) ?: $provider;
        $paymentType = strtolower(trim((string) ($input['payment_type'] ?? 'gateway')));
        if (!in_array($paymentType, ['gateway', 'bank_transfer', 'wallet', 'custom'], true)) $paymentType = 'gateway';
        $countryCode = strtoupper(trim((string) ($input['country_code'] ?? '')));
        if ($countryCode !== '' && !preg_match('/^[A-Z]{2}$/', $countryCode)) throw new RuntimeException('رمز الدولة يجب أن يكون حرفين مثل SA.');
        $iconUrl = trim((string) ($input['icon_url'] ?? ''));
        if ($iconUrl !== '' && (!filter_var($iconUrl, FILTER_VALIDATE_URL) || !str_starts_with(strtolower($iconUrl), 'https://'))) throw new RuntimeException('رابط الشعار يجب أن يكون HTTPS صالحًا.');
        $sortOrder = max(0, min(9999, (int) ($input['sort_order'] ?? 0)));
        $publicKey = trim((string) ($input['public_key'] ?? ''));
        $baseUrl = trim((string) ($input['base_url'] ?? 'https://api.moyasar.com/v1'));
        if (!filter_var($baseUrl, FILTER_VALIDATE_URL) || !str_starts_with(strtolower($baseUrl), 'https://')) {
            throw new RuntimeException('عنوان API يجب أن يكون HTTPS صالحًا.');
        }
        $methods = array_values(array_filter(array_map(static fn (mixed $value): string => strtolower(trim((string) $value)), (array) ($input['methods'] ?? [])), static fn (string $value): bool => preg_match('/^[a-z0-9_-]{2,32}$/', $value) === 1));
        $pdo = $this->database->pdo();
        $existing = $this->one($pdo, 'SELECT * FROM payment_gateway_settings WHERE provider_code = :provider AND environment = :environment', ['provider' => $provider, 'environment' => $environment]);
        $secretCiphertext = (string) ($existing['secret_ciphertext'] ?? '');
        $webhookCiphertext = (string) ($existing['webhook_secret_ciphertext'] ?? '');
        $secret = trim((string) ($input['secret_key'] ?? ''));
        $webhookSecret = trim((string) ($input['webhook_secret'] ?? ''));
        $merchantId = trim((string) ($input['merchant_id'] ?? ''));
        $clientId = trim((string) ($input['client_id'] ?? ''));
        $clientSecret = trim((string) ($input['client_secret'] ?? ''));
        if ($secret !== '') $secretCiphertext = SecretVault::encrypt($secret);
        if ($webhookSecret !== '') $webhookCiphertext = SecretVault::encrypt($webhookSecret);
        $merchantCiphertext = (string) ($existing['merchant_id_ciphertext'] ?? '');
        $clientIdCiphertext = (string) ($existing['client_id_ciphertext'] ?? '');
        $clientSecretCiphertext = (string) ($existing['client_secret_ciphertext'] ?? '');
        if ($merchantId !== '') $merchantCiphertext = SecretVault::encrypt($merchantId);
        if ($clientId !== '') $clientIdCiphertext = SecretVault::encrypt($clientId);
        if ($clientSecret !== '') $clientSecretCiphertext = SecretVault::encrypt($clientSecret);
        $enabled = !empty($input['is_enabled']) ? 1 : 0;
        if ($enabled && $provider !== 'moyasar') throw new RuntimeException('هذا المزود محفوظ كإعداد مستقبلي، ولا يمكن تفعيله قبل إضافة موصل دفع فعلي له.');
        if ($enabled && ($secretCiphertext === '' || $webhookCiphertext === '')) {
            throw new RuntimeException('لا يمكن تفعيل المزود قبل حفظ مفتاح API وسر webhook على الخادم.');
        }
        $configJson = json_encode(['base_url' => $baseUrl, 'methods' => $methods], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
        $webhookUrl = trim((string) ($input['webhook_url'] ?? '')) ?: null;
        if ($webhookUrl !== null && (!filter_var($webhookUrl, FILTER_VALIDATE_URL) || !str_starts_with(strtolower($webhookUrl), 'https://'))) throw new RuntimeException('رابط Webhook يجب أن يكون HTTPS صالحًا.');
        $minAmount = trim((string) ($input['min_amount'] ?? ''));
        $maxAmount = trim((string) ($input['max_amount'] ?? ''));
        if ($minAmount !== '' && (!is_numeric($minAmount) || (float) $minAmount < 0)) throw new RuntimeException('الحد الأدنى غير صالح.');
        if ($maxAmount !== '' && (!is_numeric($maxAmount) || (float) $maxAmount < 0)) throw new RuntimeException('الحد الأقصى غير صالح.');
        if ($minAmount !== '' && $maxAmount !== '' && (float) $minAmount > (float) $maxAmount) throw new RuntimeException('الحد الأدنى لا يمكن أن يتجاوز الحد الأقصى.');
        $allowedCountries = $this->cleanList($input['allowed_countries'] ?? []);
        $allowedCurrencies = array_map('strtoupper', $this->cleanList($input['allowed_currencies'] ?? []));
        $columns = 'provider_code, environment, display_name_ar, display_name_en, description, provider_name, payment_type, country_code, icon_url, sort_order, is_enabled, public_key, secret_ciphertext, webhook_secret_ciphertext, webhook_url, merchant_id_ciphertext, client_id_ciphertext, client_secret_ciphertext, min_amount, max_amount, allowed_countries_json, allowed_currencies_json, config_json, updated_by_user_id';
        $values = ':provider, :environment, :name, :name_en, :description, :provider_name, :payment_type, :country_code, :icon_url, :sort_order, :enabled, :public_key, :secret, :webhook, :webhook_url, :merchant_id, :client_id, :client_secret, :min_amount, :max_amount, :allowed_countries, :allowed_currencies, :config, :user_id';
        $params = ['provider' => $provider, 'environment' => $environment, 'name' => $name, 'name_en' => $nameEn, 'description' => $description, 'provider_name' => $providerName, 'payment_type' => $paymentType, 'country_code' => $countryCode ?: null, 'icon_url' => $iconUrl ?: null, 'sort_order' => $sortOrder, 'enabled' => $enabled, 'public_key' => $publicKey ?: null, 'secret' => $secretCiphertext ?: null, 'webhook' => $webhookCiphertext ?: null, 'webhook_url' => $webhookUrl, 'merchant_id' => $merchantCiphertext ?: null, 'client_id' => $clientIdCiphertext ?: null, 'client_secret' => $clientSecretCiphertext ?: null, 'min_amount' => $minAmount !== '' ? $minAmount : null, 'max_amount' => $maxAmount !== '' ? $maxAmount : null, 'allowed_countries' => json_encode($allowedCountries, JSON_UNESCAPED_UNICODE), 'allowed_currencies' => json_encode($allowedCurrencies, JSON_UNESCAPED_UNICODE), 'config' => $configJson, 'user_id' => (int) $actor['id']];
        if ($existing === null) {
            $stmt = $pdo->prepare("INSERT INTO payment_gateway_settings ($columns) VALUES ($values)");
            $stmt->execute($params);
        } else {
            $updates = 'display_name_ar=:name, display_name_en=:name_en, description=:description, provider_name=:provider_name, payment_type=:payment_type, country_code=:country_code, icon_url=:icon_url, sort_order=:sort_order, is_enabled=:enabled, public_key=:public_key, secret_ciphertext=:secret, webhook_secret_ciphertext=:webhook, webhook_url=:webhook_url, merchant_id_ciphertext=:merchant_id, client_id_ciphertext=:client_id, client_secret_ciphertext=:client_secret, min_amount=:min_amount, max_amount=:max_amount, allowed_countries_json=:allowed_countries, allowed_currencies_json=:allowed_currencies, config_json=:config, updated_by_user_id=:user_id';
            $stmt = $pdo->prepare("UPDATE payment_gateway_settings SET $updates WHERE id = :id");
            $params['id'] = (int) $existing['id'];
            $stmt->execute($params);
        }
        return $this->adminSettings();
    }

    /** @param array<string,mixed> $actor @param array<string,mixed> $input @return array<string,mixed> */
    public function deleteSettings(array $actor, int $id): array
    {
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT id, provider_code, environment, is_enabled FROM payment_gateway_settings WHERE id = :id', ['id' => $id]);
        if ($row === null) throw new RuntimeException('إعداد الدفع غير موجود.');
        $count = (int) $pdo->query("SELECT COUNT(*) FROM payment_attempts WHERE provider_code = " . $pdo->quote((string) $row['provider_code']))->fetchColumn();
        if ((int) $row['is_enabled'] === 1 || $count > 0) throw new RuntimeException('عطّل الإعداد أولاً ولا يمكن حذف مزود مرتبط بمحاولات دفع.');
        $stmt = $pdo->prepare('DELETE FROM payment_gateway_settings WHERE id = :id');
        $stmt->execute(['id' => $id]);
        return $this->adminSettings();
    }

    /** @return array<string,mixed> */
    public function testConnection(int $id): array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM payment_gateway_settings WHERE id = :id', ['id' => $id]);
        if ($row === null) throw new RuntimeException('إعداد الدفع غير موجود.');
        if ((string) $row['provider_code'] !== 'moyasar') return ['ok' => false, 'message' => 'لا يوجد موصل فعلي لهذا المزود بعد.'];
        $config = json_decode((string) ($row['config_json'] ?? ''), true);
        $url = rtrim((string) (($config['base_url'] ?? '') ?: 'https://api.moyasar.com/v1'), '/') . '/invoices';
        $secret = SecretVault::decrypt((string) ($row['secret_ciphertext'] ?? ''));
        if ($secret === '') return ['ok' => false, 'message' => 'المفتاح السري غير محفوظ.'];
        $handle = curl_init($url);
        curl_setopt_array($handle, [CURLOPT_RETURNTRANSFER => true, CURLOPT_NOBODY => true, CURLOPT_TIMEOUT => 10, CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_SSL_VERIFYPEER => true, CURLOPT_SSL_VERIFYHOST => 2, CURLOPT_USERPWD => $secret . ':']);
        curl_exec($handle);
        $error = curl_error($handle);
        $status = (int) curl_getinfo($handle, CURLINFO_RESPONSE_CODE);
        curl_close($handle);
        if ($error !== '') return ['ok' => false, 'message' => 'تعذر الوصول إلى المزود: ' . $error];
        return ['ok' => $status >= 200 && $status < 500, 'http_status' => $status, 'message' => $status >= 200 && $status < 500 ? 'تم الوصول إلى عنوان المزود.' : 'أعاد المزود استجابة غير متوقعة.'];
    }

    /** @return list<string> */
    private function jsonList(mixed $value): array
    {
        $decoded = json_decode((string) $value, true);
        return is_array($decoded) ? $this->cleanList($decoded) : [];
    }

    /** @return list<string> */
    private function cleanList(mixed $values): array
    {
        if (is_string($values)) $values = preg_split('/[,\n]+/', $values) ?: [];
        return array_values(array_unique(array_filter(array_map(static fn (mixed $value): string => trim((string) $value), is_array($values) ? $values : []), static fn (string $value): bool => $value !== '')));
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function createHostedCheckout(array $actor, int $bookingId): array
    {
        $booking = $this->bookingForActor($actor, $bookingId);
        if ($booking === null) throw new RuntimeException('الحجز غير موجود أو لا تملك صلاحية الوصول إليه.');
        if ((string) $booking['status'] !== 'pending' || strtotime((string) $booking['held_until']) <= time()) {
            throw new RuntimeException('انتهت مهلة الحجز أو لم يعد بانتظار الدفع.');
        }
        $environment = strtolower((string) ($this->appConfig['environment'] ?? 'production')) === 'production' ? 'live' : 'sandbox';
        $settings = $this->activeSettings($environment);
        if ($settings === null) throw new RuntimeException('لا توجد بوابة دفع مفعلة لهذه البيئة.');
        $gateway = $this->gateway($settings);
        $currencyCode = strtoupper((string) $booking['currency_code']);
        $minor = $this->toMinor((string) $booking['total_amount'], (int) $booking['decimal_places']);
        if ($minor < 100) throw new RuntimeException('قيمة الدفع أقل من الحد الأدنى المقبول للبوابة.');
        $existing = $this->one($this->database->pdo(), "SELECT * FROM payment_attempts WHERE booking_id = :booking_id AND provider_code = :provider AND state IN ('created','initiated','processing') ORDER BY id DESC LIMIT 1", ['booking_id' => $bookingId, 'provider' => $gateway->code()]);
        if ($existing !== null && (string) ($existing['checkout_url'] ?? '') !== '') {
            return $this->attemptView($existing);
        }
        if ($existing !== null && strtotime((string) $existing['created_at']) > time() - 300) {
            throw new RuntimeException('يوجد طلب دفع قيد المعالجة. انتظر قليلًا ثم تحقق من الحالة بدل إنشاء طلب جديد.');
        }
        $idempotencyKey = $this->uuid4();
        $pdo = $this->database->pdo();
        $stmt = $pdo->prepare('INSERT INTO payment_attempts (booking_id, provider_code, attempt_type, idempotency_key, state, amount, amount_minor, currency_id, currency_code, expires_at) VALUES (:booking_id, :provider, :type, :key, \'processing\', :amount, :minor, :currency_id, :currency_code, :expires_at)');
        $stmt->execute(['booking_id' => $bookingId, 'provider' => $gateway->code(), 'type' => 'hosted_invoice', 'key' => $idempotencyKey, 'amount' => $booking['total_amount'], 'minor' => $minor, 'currency_id' => (int) $booking['currency_id'], 'currency_code' => $currencyCode, 'expires_at' => $booking['held_until']]);
        $attemptId = (int) $pdo->lastInsertId();
        try {
            $appUrl = rtrim((string) ($this->appConfig['app_url'] ?? ''), '/');
            if ($appUrl === '' || !filter_var($appUrl, FILTER_VALIDATE_URL)) throw new RuntimeException('يجب إعداد app_url عام وصالح قبل تشغيل الدفع المستضاف.');
            $response = $gateway->createHostedInvoice([
                'amount_minor' => $minor,
                'currency_code' => $currencyCode,
                'description' => 'حجز رحلة ' . (string) $booking['booking_number'],
                'callback_url' => $appUrl . '/api/v1/index.php?route=payments/webhook/moyasar',
                'success_url' => $appUrl . '/payment/?payment_return=' . rawurlencode($idempotencyKey),
                'back_url' => $appUrl . '/payment/?payment_cancelled=1',
                'expired_at' => (new \DateTimeImmutable((string) $booking['held_until']))->format(DATE_ATOM),
                'metadata' => [
                    'rihla_attempt_id' => (string) $attemptId,
                    'rihla_booking_id' => (string) $bookingId,
                    'rihla_idempotency_key' => $idempotencyKey,
                ],
            ], $idempotencyKey);
            $invoiceId = trim((string) ($response['id'] ?? ''));
            $checkoutUrl = trim((string) ($response['url'] ?? ''));
            if ($invoiceId === '' || !filter_var($checkoutUrl, FILTER_VALIDATE_URL)) throw new RuntimeException('لم تُرجع البوابة رابط دفع مستضافًا صالحًا.');
            $paymentId = $this->ensurePaymentRow($booking, $gateway->code(), (string) ($settings['environment'] ?? $environment), $invoiceId, $response);
            $update = $pdo->prepare("UPDATE payment_attempts SET payment_id = :payment_id, provider_invoice_id = :invoice_id, state = 'initiated', provider_status = :provider_status, checkout_url = :checkout_url, response_json = :response_json, updated_at = NOW() WHERE id = :id");
            $update->execute(['payment_id' => $paymentId, 'invoice_id' => $invoiceId, 'provider_status' => (string) ($response['status'] ?? 'initiated'), 'checkout_url' => $checkoutUrl, 'response_json' => $this->safeJson($response), 'id' => $attemptId]);
            return $this->attemptView($this->one($pdo, 'SELECT * FROM payment_attempts WHERE id = :id', ['id' => $attemptId]) ?? []);
        } catch (\Throwable $e) {
            $pdo->prepare("UPDATE payment_attempts SET state = 'failed', last_error = :error, updated_at = NOW() WHERE id = :id")->execute(['error' => mb_substr($e->getMessage(), 0, 500), 'id' => $attemptId]);
            throw $e;
        }
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function attemptStatusByKey(array $actor, string $idempotencyKey): array
    {
        if (!preg_match('/^[0-9a-f-]{36}$/i', trim($idempotencyKey))) throw new RuntimeException('معرّف محاولة الدفع غير صالح.');
        $attempt = $this->one($this->database->pdo(), 'SELECT pa.*, b.booking_number, b.customer_id, b.agent_id, b.company_id, b.payment_status FROM payment_attempts pa INNER JOIN bookings b ON b.id = pa.booking_id WHERE pa.idempotency_key = :key LIMIT 1', ['key' => trim($idempotencyKey)]);
        if ($attempt === null || !$this->actorCanSeeBooking($actor, $attempt)) throw new RuntimeException('محاولة الدفع غير موجودة.');
        return $this->attemptView($attempt);
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function attemptStatus(array $actor, int $attemptId): array
    {
        $attempt = $this->one($this->database->pdo(), 'SELECT pa.*, b.booking_number, b.customer_id, b.agent_id, b.company_id, b.payment_status FROM payment_attempts pa INNER JOIN bookings b ON b.id = pa.booking_id WHERE pa.id = :id', ['id' => $attemptId]);
        if ($attempt === null || !$this->actorCanSeeBooking($actor, $attempt)) throw new RuntimeException('محاولة الدفع غير موجودة.');
        return $this->attemptView($attempt);
    }

    /** @return array<string,mixed> */
    public function handleWebhook(string $providerCode, string $rawPayload, array $headers = []): array
    {
        $wirePayload = json_decode($rawPayload, true);
        if (!is_array($wirePayload) || !array_key_exists('live', $wirePayload) || !is_bool($wirePayload['live'])) {
            throw new RuntimeException('حمولة webhook لا تحتوي بيئة live صالحة.');
        }
        $environment = $wirePayload['live'] ? 'live' : 'sandbox';
        $settings = $this->activeSettingsForProvider($providerCode, $environment);
        if ($settings === null) throw new RuntimeException('بوابة webhook غير مفعلة لهذه البيئة.');
        $gateway = $this->gateway($settings);
        $parsed = $gateway->parseWebhook($rawPayload, $headers);
        $pdo = $this->database->pdo();
        $payloadJson = $this->safeJson($parsed['payload']);
        $hash = hash('sha256', $rawPayload);
        $existingEvent = $this->one($pdo, 'SELECT processing_status, payload_hash FROM payment_webhook_events WHERE provider_code = :provider AND event_id = :event_id LIMIT 1', ['provider' => $providerCode, 'event_id' => $parsed['event_id']]);
        if ($existingEvent !== null && (string) $existingEvent['processing_status'] === 'processed' && hash_equals((string) $existingEvent['payload_hash'], $hash)) {
            return ['event_id' => $parsed['event_id'], 'status' => 'duplicate'];
        }
        $insert = $pdo->prepare('INSERT INTO payment_webhook_events (provider_code, event_id, event_type, signature_valid, payload_hash, payload_json, processing_status) VALUES (:provider, :event_id, :type, :valid, :hash, :payload, :status) ON DUPLICATE KEY UPDATE attempt_count = attempt_count + 1, signature_valid = VALUES(signature_valid), payload_hash = VALUES(payload_hash), payload_json = VALUES(payload_json), processing_status = VALUES(processing_status), last_error = NULL');
        $insert->execute(['provider' => $providerCode, 'event_id' => $parsed['event_id'], 'type' => $parsed['event_type'] ?: null, 'valid' => $parsed['valid'] ? 1 : 0, 'hash' => $hash, 'payload' => $payloadJson, 'status' => $parsed['valid'] ? 'received' : 'rejected']);
        if (!$parsed['valid']) throw new RuntimeException('فشل تحقق webhook.');
        $data = is_array($parsed['payload']['data'] ?? null) ? $parsed['payload']['data'] : $parsed['payload'];
        $providerInvoiceId = trim((string) ($data['invoice_id'] ?? $data['id'] ?? ''));
        $providerPaymentId = trim((string) ($data['payment_id'] ?? ($data['payments'][0]['id'] ?? '')));
        $attempt = $this->one($pdo, 'SELECT * FROM payment_attempts WHERE provider_code = :provider AND (provider_invoice_id = :invoice_id OR provider_payment_id = :payment_id) ORDER BY id DESC LIMIT 1', ['provider' => $providerCode, 'invoice_id' => $providerInvoiceId ?: '__none__', 'payment_id' => $providerPaymentId ?: '__none__']);
        if ($attempt === null) {
            $pdo->prepare("UPDATE payment_webhook_events SET processing_status = 'ignored', processed_at = NOW() WHERE provider_code = :provider AND event_id = :event_id")->execute(['provider' => $providerCode, 'event_id' => $parsed['event_id']]);
            return ['event_id' => $parsed['event_id'], 'status' => 'ignored'];
        }
        $providerStatus = strtolower(trim((string) ($data['status'] ?? ($data['payments'][0]['status'] ?? ''))));
        $state = $this->mapProviderState($parsed['event_type'], $providerStatus);
        $pdo->beginTransaction();
        try {
            $pdo->prepare('UPDATE payment_attempts SET provider_payment_id = COALESCE(NULLIF(:payment_id, \'\'), provider_payment_id), provider_status = :provider_status, state = :state, response_json = :response_json, completed_at = CASE WHEN :state2 IN (\'paid\',\'failed\',\'expired\',\'refunded\') THEN NOW() ELSE completed_at END, updated_at = NOW() WHERE id = :id')->execute(['payment_id' => $providerPaymentId, 'provider_status' => $providerStatus ?: $parsed['event_type'], 'state' => $state, 'state2' => $state, 'response_json' => $payloadJson, 'id' => (int) $attempt['id']]);
            $payment = $this->one($pdo, 'SELECT * FROM payments WHERE id = :id FOR UPDATE', ['id' => $attempt['payment_id']]);
            if ($payment !== null) {
                $newStatus = $state === 'paid' ? 'completed' : ($state === 'failed' ? 'failed' : ($state === 'refunded' ? 'refunded' : 'pending'));
                $internal = $state === 'paid' ? 'paid' : ($state === 'refunded' ? 'refunded' : $state);
                $pdo->prepare('UPDATE payments SET provider_payment_id = COALESCE(NULLIF(:provider_payment_id, \'\'), provider_payment_id), provider_invoice_id = COALESCE(NULLIF(:provider_invoice_id, \'\'), provider_invoice_id), provider_status = :provider_status, status = :status, internal_state = :internal_state, metadata_json = :metadata, updated_at = NOW() WHERE id = :id')->execute(['provider_payment_id' => $providerPaymentId, 'provider_invoice_id' => $providerInvoiceId, 'provider_status' => $providerStatus ?: $parsed['event_type'], 'status' => $newStatus, 'internal_state' => $internal, 'metadata' => $payloadJson, 'id' => (int) $payment['id']]);
                if ($state === 'paid') {
                    $bookingUpdate = $pdo->prepare("UPDATE bookings SET payment_status = 'paid', updated_at = NOW() WHERE id = :id AND status = 'pending' AND held_until > NOW()");
                    $bookingUpdate->execute(['id' => (int) $attempt['booking_id']]);
                    if ($bookingUpdate->rowCount() > 0 || (string) ($attempt['payment_status'] ?? '') === 'paid') $this->invoices->issueForPayment($pdo, (int) $payment['id']);
                }
                if ($state === 'refunded') $pdo->prepare("UPDATE bookings SET payment_status = 'refunded', updated_at = NOW() WHERE id = :id")->execute(['id' => (int) $attempt['booking_id']]);
            }
            $pdo->prepare("UPDATE payment_webhook_events SET processing_status = 'processed', processed_at = NOW(), last_error = NULL WHERE provider_code = :provider AND event_id = :event_id")->execute(['provider' => $providerCode, 'event_id' => $parsed['event_id']]);
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            $pdo->prepare("UPDATE payment_webhook_events SET processing_status = 'failed', last_error = :error WHERE provider_code = :provider AND event_id = :event_id")->execute(['error' => mb_substr($e->getMessage(), 0, 500), 'provider' => $providerCode, 'event_id' => $parsed['event_id']]);
            throw $e;
        }
        return ['event_id' => $parsed['event_id'], 'status' => $state];
    }

    /**
     * تنفيذ استرداد آمن على ثلاث مراحل (FIN-REF-01):
     *   1) مرحلة تحضير داخل معاملة قصيرة: قفل صف الدفع (FOR UPDATE) لمنع الاسترداد المزدوج المتزامن،
     *      والتحقق من المتبقي، وإدراج صف الاسترداد بحالة «pending»، ثم إغلاق المعاملة.
     *   2) نداء بوابة الدفع **خارج** المعاملة (عملية شبكة خارجية لا يجوز حبس قفل قاعدة البيانات حولها).
     *   3) مرحلة إتمام داخل معاملة قصيرة: تحديث حالة الاسترداد/الدفع/الحجز، وترحيل **قيد مقابل نسبي**
     *      في دفتر الشركة بمقدار المبلغ المسترد فقط.
     * Idempotency: يقبل مفتاحًا اختياريًا من المستدعي يُشتق منه مفتاح حتمي؛ إعادة الإرسال بالمفتاح نفسه
     * لا تُنشئ استردادًا ثانيًا (محمي أيضًا بفهرس `uq_refunds_idempotency`).
     *
     * @param array<string,mixed> $actor @return array<string,mixed>
     */
    public function refund(array $actor, int $paymentId, ?string $amount, string $reason, ?string $idempotencyKey = null): array
    {
        $pdo = $this->database->pdo();

        // ---- المرحلة 1: تحضير الاسترداد وقفله لمنع الازدواج ----
        $prepared = $this->database->transaction(function (PDO $pdo) use ($actor, $paymentId, $amount, $reason, $idempotencyKey): array {
            $payment = $this->one($pdo, 'SELECT p.*, b.booking_number, b.company_id FROM payments p INNER JOIN bookings b ON b.id = p.booking_id WHERE p.id = :id FOR UPDATE', ['id' => $paymentId]);
            if ($payment === null) throw new RuntimeException('الدفع غير موجود.');
            $currency = $this->one($pdo, 'SELECT decimal_places, code FROM currencies WHERE id = :id', ['id' => (int) $payment['currency_id']]);
            if ($currency === null) throw new RuntimeException('عملة الدفع غير موجودة.');
            $key = ($idempotencyKey !== null && trim($idempotencyKey) !== '') ? $this->idempotencyUuid(trim($idempotencyKey)) : $this->uuid4();
            $existing = $this->one($pdo, 'SELECT id, status, provider_refund_id FROM refunds WHERE idempotency_key = :key LIMIT 1', ['key' => $key]);
            if ($existing !== null) {
                return ['existing' => ['refund_id' => (int) $existing['id'], 'status' => (string) $existing['status'], 'provider_status' => (string) ($existing['provider_refund_id'] ?? ''), 'idempotent' => true]];
            }
            $sumStmt = $pdo->prepare('SELECT COALESCE(SUM(amount), 0) FROM refunds WHERE payment_id = :payment_id AND status IN (\'pending\',\'completed\')');
            $sumStmt->execute(['payment_id' => $paymentId]);
            $refundedAmount = (float) $sumStmt->fetchColumn();
            $requestedAmount = $amount === null || trim($amount) === '' ? (string) $payment['amount'] : trim($amount);
            if (!preg_match('/^\d{1,12}(?:\.\d{1,2})?$/', $requestedAmount) || (float) $requestedAmount <= 0) throw new RuntimeException('قيمة الاسترداد غير صالحة.');
            if ((float) $requestedAmount > ((float) $payment['amount'] - $refundedAmount + 0.00001)) throw new RuntimeException('قيمة الاسترداد تتجاوز المتبقي القابل للاسترداد.');
            $providerId = trim((string) ($payment['provider_payment_id'] ?? ''));
            if ($providerId === '') throw new RuntimeException('هذا الدفع لا يملك معرّفًا لدى مزود خارجي، ولا يمكن تنفيذ استرداد إلكتروني له من هذه الشاشة.');
            $paymentEnvironment = strtolower((string) ($payment['gateway_environment'] ?? ''));
            if (!in_array($paymentEnvironment, ['sandbox', 'live'], true)) $paymentEnvironment = strtolower((string) ($this->appConfig['environment'] ?? 'production')) === 'production' ? 'live' : 'sandbox';
            $settings = $this->activeSettings($paymentEnvironment);
            if ($settings === null) throw new RuntimeException('بوابة الدفع غير مفعلة في بيئة هذه العملية.');
            // :amount كان مكررًا لعمودي amount و net_refund_amount، وهو غير مدعوم مع PDO::ATTR_EMULATE_PREPARES = false.
            $stmt = $pdo->prepare('INSERT INTO refunds (payment_id, currency_id, amount, status, provider_payment_id, idempotency_key, reason_ar, approved_by_user_id, net_refund_amount) VALUES (:payment_id, :currency_id, :amount, \'pending\', :provider_payment_id, :key, :reason, :user_id, :net_refund_amount)');
            $stmt->execute(['payment_id' => $paymentId, 'currency_id' => (int) $payment['currency_id'], 'amount' => $requestedAmount, 'provider_payment_id' => $providerId, 'key' => $key, 'reason' => Security::cleanText($reason ?: 'استرداد بناءً على طلب الإدارة', 500), 'user_id' => (int) $actor['id'], 'net_refund_amount' => $requestedAmount]);
            return [
                'payment' => $payment,
                'currency' => $currency,
                'refund_id' => (int) $pdo->lastInsertId(),
                'key' => $key,
                'requested_amount' => $requestedAmount,
                'refunded_amount' => $refundedAmount,
                'provider_id' => $providerId,
                'gateway' => $this->gateway($settings),
            ];
        });

        if (isset($prepared['existing'])) {
            return $prepared['existing'];
        }

        // ---- المرحلة 2: نداء البوابة خارج المعاملة ----
        try {
            $response = $prepared['gateway']->refund($prepared['provider_id'], $this->toMinor((string) $prepared['requested_amount'], (int) $prepared['currency']['decimal_places']), $prepared['key']);
        } catch (\Throwable $e) {
            $pdo->prepare("UPDATE refunds SET status = 'failed', failure_reason = :reason WHERE id = :id")->execute(['reason' => mb_substr($e->getMessage(), 0, 500), 'id' => (int) $prepared['refund_id']]);
            throw $e;
        }

        // ---- المرحلة 3: إتمام الاسترداد وترحيل القيد المقابل ----
        $providerStatus = strtolower((string) ($response['status'] ?? ''));
        $completed = in_array($providerStatus, ['refunded', 'paid', 'captured', 'completed'], true);
        $feeAmount = $this->minorToDecimal((int) ($response['fee'] ?? 0), (int) $prepared['currency']['decimal_places']);
        $netRefund = number_format(max(0, (float) $prepared['requested_amount'] - (float) $feeAmount), 2, '.', '');
        return $this->database->transaction(function (PDO $pdo) use ($prepared, $response, $providerStatus, $completed, $feeAmount, $netRefund, $actor): array {
            $refundId = (int) $prepared['refund_id'];
            $current = $this->one($pdo, 'SELECT status FROM refunds WHERE id = :id FOR UPDATE', ['id' => $refundId]);
            if ($current !== null && (string) $current['status'] === 'completed') {
                return ['refund_id' => $refundId, 'status' => 'completed', 'provider_status' => $providerStatus, 'idempotent' => true];
            }
            $pdo->prepare('UPDATE refunds SET status = :status, provider_refund_id = :provider_refund_id, gateway_fee_amount = :fee, net_refund_amount = :net, refunded_at = CASE WHEN :completed = 1 THEN NOW() ELSE refunded_at END WHERE id = :id')->execute(['status' => $completed ? 'completed' : 'pending', 'provider_refund_id' => (string) ($response['id'] ?? ''), 'fee' => $feeAmount, 'net' => $netRefund, 'completed' => $completed ? 1 : 0, 'id' => $refundId]);
            if ($completed) {
                $payment = $prepared['payment'];
                $requestedAmount = (string) $prepared['requested_amount'];
                $newTotal = (float) $prepared['refunded_amount'] + (float) $requestedAmount;
                $isFull = $newTotal + 0.00001 >= (float) $payment['amount'];
                $pdo->prepare('UPDATE payments SET internal_state = :internal_state, status = :status, updated_at = NOW() WHERE id = :id')->execute(['internal_state' => $isFull ? 'refunded' : 'partially_refunded', 'status' => $isFull ? 'refunded' : 'completed', 'id' => (int) $payment['id']]);
                if ($isFull) $pdo->prepare("UPDATE bookings SET payment_status = 'refunded', updated_at = NOW() WHERE id = :id")->execute(['id' => (int) $payment['booking_id']]);
                // قيد مقابل نسبي: عكس الإيراد مقابل متحصلات العملاء بمقدار المبلغ المسترد فقط (idempotent عبر reference=refund:{id}).
                $this->postRefundLedgerEntry($pdo, (int) $payment['company_id'], (int) $payment['currency_id'], $requestedAmount, $refundId, (int) $actor['id'], 'استرداد دفعة الحجز ' . (string) ($payment['booking_number'] ?? ''));
            }
            return ['refund_id' => $refundId, 'status' => $completed ? 'completed' : 'pending', 'provider_status' => $providerStatus];
        });
    }

    /**
     * يُرحّل قيدًا مقابلًا نسبيًا لاسترداد في دفتر الشركة: مدين «إيرادات الخدمة» / دائن «متحصلات العملاء».
     * القيد مرتبط بمرجع `refund:{refundId}` فيمنع تكراره عبر حراسة `entry_key` في المحرك.
     */
    private function postRefundLedgerEntry(PDO $pdo, int $companyId, int $currencyId, string $amount, int $refundId, int $actorId, string $note): void
    {
        if ($companyId < 1) {
            throw new RuntimeException('تعذّر ترحيل قيد الاسترداد: الحجز بلا شركة مرتبطة.');
        }
        $result = $this->callProcedure($pdo, 'sp_account_post_entry', [
            'p_company_id' => $companyId,
            'p_currency_id' => $currencyId,
            'p_debit_code' => 'service_revenue',
            'p_debit_name' => 'إيرادات الخدمة',
            'p_debit_type' => 'income',
            'p_credit_code' => 'customer_collections',
            'p_credit_name' => 'متحصلات العملاء',
            'p_credit_type' => 'asset',
            'p_amount' => number_format((float) $amount, 2, '.', ''),
            'p_transaction_type' => 'booking_payment_refunded',
            'p_reference_type' => 'refund',
            'p_reference_id' => $refundId,
            'p_note_ar' => mb_substr($note, 0, 500),
            'p_actor_user_id' => $actorId,
        ], ['p_debit_tx_id', 'p_credit_tx_id', 'p_error']);
        $error = trim((string) ($result['p_error'] ?? ''));
        if ($error !== '') {
            throw new RuntimeException($error);
        }
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function adminInvoices(array $actor, int $limit = 100): array
    {
        $limit = max(1, min(200, $limit));
        $rows = $this->database->pdo()->query('SELECT i.id, i.invoice_number, i.booking_id, i.payment_id, i.invoice_type, i.status, i.subtotal_amount, i.tax_amount, i.total_amount, i.tax_rate, i.issued_at, i.created_at, b.booking_number, cu.code AS currency_code FROM invoices i LEFT JOIN bookings b ON b.id = i.booking_id INNER JOIN currencies cu ON cu.id = i.currency_id ORDER BY i.id DESC LIMIT ' . $limit)->fetchAll();
        return ['items' => $rows];
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function adminPayments(array $actor, int $limit = 100): array
    {
        $limit = max(1, min(200, $limit));
        $rows = $this->database->pdo()->query('SELECT p.id, p.booking_id, b.booking_number, p.amount, cu.code AS currency_code, p.payment_method, p.payment_channel, p.gateway_provider, p.provider_payment_id, p.provider_invoice_id, p.provider_status, p.status, p.internal_state, p.provider_fee_amount, p.provider_net_amount, p.created_at, p.updated_at FROM payments p INNER JOIN bookings b ON b.id = p.booking_id INNER JOIN currencies cu ON cu.id = p.currency_id ORDER BY p.id DESC LIMIT ' . $limit)->fetchAll();
        return ['items' => $rows];
    }

    /** @param array<string,mixed> $settings */
    private function gateway(array $settings): PaymentGatewayInterface
    {
        $provider = (string) ($settings['provider_code'] ?? '');
        if ($provider === 'moyasar') {
            $config = json_decode((string) ($settings['config_json'] ?? ''), true);
            $config = is_array($config) ? $config : [];
            return new MoyasarGateway(['secret' => SecretVault::decrypt((string) ($settings['secret_ciphertext'] ?? '')), 'webhook_secret' => SecretVault::decrypt((string) ($settings['webhook_secret_ciphertext'] ?? '')), 'base_url' => (string) ($config['base_url'] ?? 'https://api.moyasar.com/v1')]);
        }
        throw new RuntimeException('محول مزود الدفع غير موجود.');
    }

    /** @return array<string,mixed>|null */
    private function activeSettings(string $environment): ?array
    {
        return $this->activeSettingsForProvider('moyasar', $environment);
    }

    /** @return array<string,mixed>|null */
    private function activeSettingsForProvider(string $provider, string $environment): ?array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM payment_gateway_settings WHERE provider_code = :provider AND environment = :environment AND is_enabled = 1 LIMIT 1', ['provider' => $provider, 'environment' => $environment]);
        if ($row === null) return null;
        $gateway = $this->gateway($row);
        return $gateway->isConfigured() ? $row : null;
    }

    /** @param array<string,mixed> $booking @return int */
    private function ensurePaymentRow(array $booking, string $provider, string $environment, string $invoiceId, array $response): int
    {
        $pdo = $this->database->pdo();
        $existing = $this->one($pdo, 'SELECT id FROM payments WHERE booking_id = :booking_id AND provider_invoice_id = :invoice_id LIMIT 1', ['booking_id' => (int) $booking['id'], 'invoice_id' => $invoiceId]);
        if ($existing !== null) return (int) $existing['id'];
        $bookingPayment = $this->one($pdo, 'SELECT id FROM payments WHERE booking_id = :booking_id ORDER BY id DESC LIMIT 1', ['booking_id' => (int) $booking['id']]);
        if ($bookingPayment !== null) {
            $update = $pdo->prepare("UPDATE payments SET payment_method = 'card', payment_channel = :channel, gateway_provider = :provider, gateway_environment = :environment, provider_invoice_id = :invoice_id, provider_status = :provider_status, status = 'pending', internal_state = 'initiated', provider_currency_code = :currency_code, metadata_json = :metadata, updated_at = NOW() WHERE id = :id");
            $update->execute(['channel' => $provider, 'provider' => $provider, 'environment' => $environment, 'invoice_id' => $invoiceId, 'provider_status' => (string) ($response['status'] ?? 'initiated'), 'currency_code' => (string) $booking['currency_code'], 'metadata' => $this->safeJson($response), 'id' => (int) $bookingPayment['id']]);
            return (int) $bookingPayment['id'];
        }
        $stmt = $pdo->prepare("INSERT INTO payments (booking_id, currency_id, amount, payment_method, payment_channel, gateway_provider, gateway_environment, provider_invoice_id, provider_status, status, internal_state, provider_currency_code, metadata_json) VALUES (:booking_id, :currency_id, :amount, 'card', :channel, :provider, :environment, :invoice_id, :provider_status, 'pending', 'initiated', :currency_code, :metadata)");
        $stmt->execute(['booking_id' => (int) $booking['id'], 'currency_id' => (int) $booking['currency_id'], 'amount' => $booking['total_amount'], 'channel' => $provider, 'provider' => $provider, 'environment' => $environment, 'invoice_id' => $invoiceId, 'provider_status' => (string) ($response['status'] ?? 'initiated'), 'currency_code' => (string) $booking['currency_code'], 'metadata' => $this->safeJson($response)]);
        return (int) $pdo->lastInsertId();
    }

    /** @param array<string,mixed> $attempt @return array<string,mixed> */
    private function attemptView(array $attempt): array
    {
        return ['id' => (int) $attempt['id'], 'booking_id' => (int) $attempt['booking_id'], 'booking_number' => (string) ($attempt['booking_number'] ?? ''), 'state' => (string) $attempt['state'], 'provider_status' => (string) ($attempt['provider_status'] ?? ''), 'checkout_url' => (string) ($attempt['checkout_url'] ?? ''), 'amount' => (string) $attempt['amount'], 'currency_code' => (string) $attempt['currency_code'], 'expires_at' => (string) ($attempt['expires_at'] ?? ''), 'created_at' => (string) $attempt['created_at']];
    }

    /** @param array<string,mixed> $actor @return array<string,mixed>|null */
    private function bookingForActor(array $actor, int $bookingId): ?array
    {
        $row = $this->one($this->database->pdo(), 'SELECT b.*, cu.code AS currency_code, cu.decimal_places, b.customer_id, b.agent_id, b.company_id FROM bookings b INNER JOIN currencies cu ON cu.id = b.currency_id WHERE b.id = :id LIMIT 1', ['id' => $bookingId]);
        if ($row === null || !$this->actorCanSeeBooking($actor, $row)) return null;
        return $row;
    }

    /** @param array<string,mixed> $actor @param array<string,mixed> $row */
    private function actorCanSeeBooking(array $actor, array $row): bool
    {
        if (in_array('super_admin', (array) ($actor['roles'] ?? []), true)) return true;
        if (($actor['customer_id'] ?? null) !== null && (int) $row['customer_id'] === (int) $actor['customer_id']) return true;
        if (($actor['agent_id'] ?? null) !== null && (int) $row['agent_id'] === (int) $actor['agent_id']) return true;
        return ($actor['company_id'] ?? null) !== null && (int) $row['company_id'] === (int) $actor['company_id'] && in_array('view_company_bookings', (array) ($actor['permissions'] ?? []), true);
    }

    private function mapProviderState(string $eventType, string $status): string
    {
        $value = strtolower($eventType . ' ' . $status);
        if (str_contains($value, 'refund')) return 'refunded';
        if (str_contains($value, 'paid') || str_contains($value, 'captured') || str_contains($value, 'verified')) return 'paid';
        if (str_contains($value, 'fail') || str_contains($value, 'cancel') || str_contains($value, 'void')) return 'failed';
        if (str_contains($value, 'expired')) return 'expired';
        return 'processing';
    }

    private function toMinor(string $amount, int $places): int
    {
        $amount = trim($amount);
        if (preg_match('/^(\d+)(?:\.(\d+))?$/', $amount, $m) !== 1) throw new RuntimeException('قيمة مالية غير صالحة.');
        $fraction = str_pad(substr((string) ($m[2] ?? ''), 0, $places), $places, '0');
        return ((int) $m[1] * (10 ** $places)) + (int) ($fraction === '' ? 0 : $fraction);
    }

    private function minorToDecimal(int $minor, int $places): string
    {
        if ($places === 0) return (string) $minor;
        $factor = 10 ** $places;
        return number_format($minor / $factor, $places, '.', '');
    }

    /** @param array<string,mixed> $value */
    private function safeJson(array $value): string
    {
        unset($value['secret_token']);
        if (isset($value['data']) && is_array($value['data'])) unset($value['data']['secret_token']);
        return json_encode($value, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    }

    private function uuid4(): string
    {
        $bytes = random_bytes(16);
        $bytes[6] = chr((ord($bytes[6]) & 0x0f) | 0x40);
        $bytes[8] = chr((ord($bytes[8]) & 0x3f) | 0x80);
        return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($bytes), 4));
    }

    /** مفتاح حتمي (UUID بصيغة `char(36)`) مُشتق من مفتاح المستدعي لضمان idempotency إعادة الإرسال. */
    private function idempotencyUuid(string $key): string
    {
        $hex = md5($key);
        return substr($hex, 0, 8) . '-' . substr($hex, 8, 4) . '-' . substr($hex, 12, 4) . '-' . substr($hex, 16, 4) . '-' . substr($hex, 20, 12);
    }

    /**
     * يُنفّذ إجراءً مخزّنًا بمعاملات إدخال مسمّاة ومعاملات إخراج (OUT) عبر متغيّرات جلسة.
     *
     * @param array<string, mixed> $inParams اسم المعامل => القيمة
     * @param list<string> $outParams أسماء معاملات الإخراج
     * @return array<string, mixed>
     */
    private function callProcedure(PDO $pdo, string $procedure, array $inParams, array $outParams = []): array
    {
        $placeholders = [];
        $bindings = [];
        foreach ($inParams as $name => $value) {
            $placeholder = ':' . $name;
            $placeholders[] = $placeholder;
            $bindings[$placeholder] = $value;
        }
        foreach ($outParams as $name) {
            $placeholders[] = '@' . $name;
        }
        $statement = $pdo->prepare(sprintf('CALL `%s`(%s)', preg_replace('/[^a-zA-Z0-9_]/', '', $procedure), implode(', ', $placeholders)));
        foreach ($bindings as $placeholder => $value) {
            $statement->bindValue($placeholder, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $statement->execute();
        while ($statement->nextRowset()) {
        }
        if ($outParams === []) {
            return [];
        }
        $columns = [];
        foreach ($outParams as $name) {
            $columns[] = '@' . $name . ' AS `' . preg_replace('/[^a-zA-Z0-9_]/', '', $name) . '`';
        }
        $row = $this->one($pdo, 'SELECT ' . implode(', ', $columns), []);
        return is_array($row) ? $row : [];
    }

    /** @param array<string,mixed> $params @return array<string,mixed>|null */
    private function one(PDO $pdo, string $sql, array $params = []): ?array
    {
        $statement = $pdo->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }
}

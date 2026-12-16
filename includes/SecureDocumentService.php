<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;

/**
 * رفع آمن لوثائق المسافرين (صورة الجواز). التخزين غير قابل للتنفيذ والوصول غير عام،
 * وتمرير الاستجابة عبر نقطة محمية تتحقق من ملكية العميل أو صلاحية الإدارة.
 * لا تُسجَّل بيانات الجواز في سجلات الأخطاء أو التدقيق.
 */
final class SecureDocumentService
{
    private const MAX_BYTES = 5 * 1024 * 1024;
    private const MIME_MAP = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
        'application/pdf' => 'pdf',
    ];

    public function __construct(private Database $database)
    {
    }

    /**
     * حفظ وثيقة وربطها بمسافر/حجز. يعيد المسار النسبي.
     * @return array{path:string, mime_type:string, size:int}
     */
    public function storePassportImage(array $actor, array $file, ?int $passengerId = null, ?int $bookingId = null): array
    {
        $error = (int) ($file['error'] ?? UPLOAD_ERR_NO_FILE);
        if ($error !== UPLOAD_ERR_OK) {
            Response::error('تعذّر رفع الملف، أعد المحاولة.', 'VALIDATION_ERROR', 422);
        }
        $size = (int) ($file['size'] ?? 0);
        if ($size < 1 || $size > self::MAX_BYTES) {
            Response::error('حجم الملف يجب أن يكون بين 1 بايت و5 ميجابايت.', 'VALIDATION_ERROR', 422);
        }
        $tmp = (string) ($file['tmp_name'] ?? '');
        if ($tmp === '' || !is_uploaded_file($tmp)) {
            Response::error('الملف المرفوع غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = (string) $finfo->file($tmp);
        if (!isset(self::MIME_MAP[$mime])) {
            Response::error('صيغة الملف غير مدعومة (يُسمح بالصور وPDF).', 'VALIDATION_ERROR', 422);
        }
        // التحقق من أن الصورة صورة حقيقية (لا ملف مقنّع).
        if (str_starts_with($mime, 'image/') && @getimagesize($tmp) === false) {
            Response::error('الصورة تالفة أو غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        $folder = APP_ROOT . '/uploads/documents';
        if (!is_dir($folder) && !mkdir($folder, 0755, true) && !is_dir($folder)) {
            Response::error('تعذّر تجهيز مجلد الوثائق.', 'SERVER_ERROR', 500);
        }
        $this->hardenFolder($folder);
        $extension = self::MIME_MAP[$mime];
        $filename = 'doc_' . bin2hex(random_bytes(16)) . '.' . $extension;
        $relative = 'uploads/documents/' . $filename;
        if (!move_uploaded_file($tmp, APP_ROOT . '/' . $relative)) {
            Response::error('تعذّر حفظ الملف.', 'SERVER_ERROR', 500);
        }
        @chmod(APP_ROOT . '/' . $relative, 0640);
        // ربط بالمسافر عند توفره، دون تسجيل رقم الجواز أو أي بيانات حساسة.
        if ($passengerId !== null && $passengerId > 0) {
            $this->database->pdo()->prepare('UPDATE passengers SET passport_image_path = :path WHERE id = :id AND customer_id <=> :customer_id')
                ->execute(['path' => $relative, 'id' => $passengerId, 'customer_id' => $actor['customer_id'] ?? null]);
        }
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null, null, 'passport_document_uploaded', 'document', $passengerId,
            null, ['mime_type' => $mime, 'size' => $size, 'booking_id' => $bookingId]
        );
        return ['path' => $relative, 'mime_type' => $mime, 'size' => $size];
    }

    /** يتحقق أن الوثيقة مملوكة للعميل (أو لمدير له صلاحية). يعيد المسار المطلق. */
    public function resolveOwnedPath(array $actor, string $relativePath): string
    {
        $safe = $this->normalizeRelative($relativePath);
        if ($safe === null) Response::error('مسار الوثيقة غير صالح.', 'VALIDATION_ERROR', 422);
        $absolute = APP_ROOT . '/' . $safe;
        if (!is_file($absolute)) Response::error('الوثيقة غير موجودة.', 'NOT_FOUND', 404);
        $isAdmin = in_array('super_admin', $actor['roles'] ?? [], true)
            || in_array('manage_users', $actor['permissions'] ?? [], true)
            || in_array('view_all_bookings', $actor['permissions'] ?? [], true)
            || in_array('manage_passenger_fields', $actor['permissions'] ?? [], true);
        if (!$isAdmin) {
            $customerId = (int) ($actor['customer_id'] ?? 0);
            $statement = $this->database->pdo()->prepare('SELECT COUNT(*) FROM passengers WHERE passport_image_path = :path AND customer_id = :customer_id');
            $statement->execute(['path' => $safe, 'customer_id' => $customerId]);
            if ((int) $statement->fetchColumn() === 0) {
                Response::error('لا تملك صلاحية الوصول إلى هذه الوثيقة.', 'FORBIDDEN', 403);
            }
        }
        return $absolute;
    }

    private function normalizeRelative(string $path): ?string
    {
        $path = trim($path);
        if ($path === '' || str_contains($path, '..') || str_starts_with($path, '/') || str_contains($path, '\\')) return null;
        if (preg_match('~^uploads/documents/doc_[a-f0-9]{32}\.(jpg|png|webp|pdf)$~', $path) !== 1) return null;
        return $path;
    }

    private function hardenFolder(string $folder): void
    {
        $htaccess = $folder . '/.htaccess';
        $rules = "# حظر التنفيذ المباشر والوصول العام للوثائق\nphp_flag engine off\n<IfModule mod_authz_core.c>\n    Require all denied\n</IfModule>\n<IfModule !mod_authz_core.c>\n    Order allow,deny\n    Deny from all\n</IfModule>\n";
        if (!is_file($htaccess) || file_get_contents($htaccess) !== $rules) {
            @file_put_contents($htaccess, $rules);
        }
        $index = $folder . '/index.html';
        if (!is_file($index)) @file_put_contents($index, '');
    }
}

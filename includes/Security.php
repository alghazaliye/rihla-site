<?php
declare(strict_types=1);

namespace App\Includes;

final class Security
{
    /** @return array<string, mixed> */
    public static function jsonInput(): array
    {
        $contentType = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? ''));
        if (!str_contains($contentType, 'application/json')) {
            Response::error('نوع البيانات غير مدعوم. يجب إرسال JSON.', 'VALIDATION_ERROR', 415);
        }

        $raw = file_get_contents('php://input');
        if ($raw === false || trim($raw) === '') {
            Response::error('بيانات الطلب مطلوبة.', 'VALIDATION_ERROR', 422);
        }

        try {
            $input = json_decode($raw, true, 512, JSON_THROW_ON_ERROR);
        } catch (\JsonException) {
            Response::error('صيغة JSON غير صالحة.', 'VALIDATION_ERROR', 422);
        }

        if (!is_array($input)) {
            Response::error('بيانات الطلب غير صالحة.', 'VALIDATION_ERROR', 422);
        }

        return $input;
    }

    public static function cleanText(mixed $value, int $maxLength = 255): string
    {
        $value = trim((string) $value);
        $value = preg_replace('/\s+/u', ' ', $value) ?? '';

        if ($value === '' || mb_strlen($value) > $maxLength) {
            throw new \InvalidArgumentException('القيمة المدخلة غير صالحة.');
        }

        return $value;
    }

    /**
     * نص اختياري: يُعيد '' عند القيمة الفارغة بدل رمي استثناء (بخلاف cleanText)،
     * ويقصّ الطول إلى الحد الأقصى. تُستخدم لحقول الإعدادات غير الإلزامية التي قد تُترك فارغة.
     */
    public static function optionalText(mixed $value, int $maxLength = 255): string
    {
        $text = trim((string) $value);
        $text = preg_replace('/\s+/u', ' ', $text) ?? '';

        return mb_strlen($text) > $maxLength ? mb_substr($text, 0, $maxLength) : $text;
    }

    public static function csrfToken(): string
    {
        if (empty($_SESSION['csrf_token'])) {
            $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
        }

        return (string) $_SESSION['csrf_token'];
    }

    public static function assertCsrf(): void
    {
        $token = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '';
        $expected = (string) ($_SESSION['csrf_token'] ?? '');
        if (!is_string($token) || $token === '' || $expected === '' || !hash_equals($expected, $token)) {
            Response::error('انتهت جلسة الحماية. يرجى تحديث الصفحة والمحاولة مجددًا.', 'CSRF_VALIDATION_FAILED', 403);
        }
    }

    /**
     * حماية CSRF مع السماح لطلبات تطبيق Android المصادَقة برمز Bearer فقط.
     * هجمات CSRF تعتمد على إرسال الكوكي تلقائيًا من المتصفح؛ وبما أن طلبات التطبيق
     * لا تحمل كوكي جلسة (تعتمد رأس Authorization فقط) فإنها غير عرضة لها ولا تحتاج رمز CSRF.
     * أما طلبات الويب القائمة على الجلسة فتبقى محمية كما هي.
     */
    public static function assertCsrfOrBearer(): void
    {
        if (empty($_SESSION['user_id']) && self::hasBearerToken()) {
            return;
        }
        self::assertCsrf();
    }

    public static function hasBearerToken(): bool
    {
        return preg_match('/^Bearer\s+\S+/i', self::authorizationHeader()) === 1;
    }

    /**
     * يقرأ ترويسة Authorization بموثوقية عبر بيئات الخادم المختلفة.
     * بعض تهيئات Apache (وmod_php/CGI) تحجب Authorization من $_SERVER، لذا نرجع
     * أيضًا إلى apache_request_headers()/getallheaders() لضمان عمل مصادقة Bearer.
     */
    public static function authorizationHeader(): string
    {
        $header = (string) ($_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
        if ($header !== '') {
            return $header;
        }
        $collector = function_exists('apache_request_headers')
            ? 'apache_request_headers'
            : (function_exists('getallheaders') ? 'getallheaders' : null);
        if ($collector !== null) {
            foreach ((array) $collector() as $name => $value) {
                if (strcasecmp((string) $name, 'Authorization') === 0) {
                    return (string) $value;
                }
            }
        }
        return '';
    }

    public static function escape(string|null $value): string
    {
        return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /**
     * التحقق من صحة الرابط المختصر (Slug): حروف لاتينية صغيرة وأرقام وشرطات فقط.
     */
    public static function slug(mixed $value, int $maxLength = 120): string
    {
        $value = strtolower(trim((string) $value));
        $value = preg_replace('/[^a-z0-9\-]+/u', '-', $value) ?? '';
        $value = preg_replace('/-+/', '-', $value) ?? '';
        $value = trim($value, '-');
        if ($value === '' || strlen($value) > $maxLength) {
            throw new \InvalidArgumentException('الرابط المختصر (Slug) غير صالح؛ استخدم حروفاً لاتينية وأرقاماً وشرطات.');
        }
        return $value;
    }

    /**
     * تنقية محتوى HTML المسموح (يمنع السكربتات والأحداث والدوال غير الآمنة).
     * تُستخدم لعنصر "أكواد HTML آمنة" في منشئ الصفحات.
     */
    public static function sanitizeHtml(string $html): string
    {
        $html = trim($html);
        if ($html === '') {
            return '';
        }
        if (mb_strlen($html) > 200000) {
            throw new \InvalidArgumentException('محتوى HTML أكبر من الحد المسموح.');
        }

        $allowedTags = ['p','br','strong','b','em','i','u','s','ul','ol','li','h1','h2','h3','h4','h5','h6','a','img','table','thead','tbody','tfoot','tr','td','th','blockquote','span','div','figure','figcaption','hr','code','pre','iframe','section','article','small','mark'];
        $allowedAttrs = ['href','src','alt','title','class','width','height','loading','target','rel','colspan','rowspan','allow','allowfullscreen','frameborder','referrerpolicy'];

        $doc = new \DOMDocument('1.0', 'UTF-8');
        $previous = libxml_use_internal_errors(true);
        $doc->loadHTML('<?xml encoding="UTF-8"><div id="rh-sanitize-root">' . $html . '</div>', LIBXML_HTML_NOIMPLIED | LIBXML_HTML_NODEFDTD);
        libxml_clear_errors();
        libxml_use_internal_errors($previous);

        $root = $doc->getElementById('rh-sanitize-root');
        if (!$root instanceof \DOMElement && $doc->documentElement instanceof \DOMElement) {
            $root = $doc->documentElement;
        }
        if (!$root instanceof \DOMElement) {
            return '';
        }

        self::sanitizeNode($root, $allowedTags, $allowedAttrs);

        $output = '';
        foreach ($root->childNodes as $child) {
            $output .= (string) $doc->saveHTML($child);
        }
        return trim($output);
    }

    /** @param list<string> $allowedTags @param list<string> $allowedAttrs */
    private static function sanitizeNode(\DOMNode $node, array $allowedTags, array $allowedAttrs): void
    {
        foreach (iterator_to_array($node->childNodes) as $child) {
            if ($child instanceof \DOMComment) {
                $node->removeChild($child);
                continue;
            }
            if (!($child instanceof \DOMElement)) {
                continue;
            }
            $tag = strtolower($child->tagName);
            if (in_array($tag, ['script', 'style', 'object', 'embed', 'form', 'input', 'button', 'link', 'meta', 'base', 'svg'], true)) {
                $node->removeChild($child);
                continue;
            }
            if (!in_array($tag, $allowedTags, true)) {
                self::sanitizeNode($child, $allowedTags, $allowedAttrs);
                while ($child->firstChild !== null) {
                    $node->insertBefore($child->firstChild, $child);
                }
                $node->removeChild($child);
                continue;
            }
            if ($child->hasAttributes()) {
                $names = [];
                foreach ($child->attributes as $attribute) {
                    $names[] = $attribute->name;
                }
                foreach ($names as $name) {
                    $lower = strtolower($name);
                    $value = (string) $child->getAttribute($name);
                    if (str_starts_with($lower, 'on') || !in_array($lower, $allowedAttrs, true)) {
                        $child->removeAttribute($name);
                        continue;
                    }
                    if (in_array($lower, ['href', 'src'], true)) {
                        $trimmed = trim($value);
                        if ($trimmed !== ''
                            && !preg_match('~^(https?:)?//~i', $trimmed)
                            && !preg_match('~^(/|\./|\.\./|\?|#)~', $trimmed)
                            && !preg_match('~^(mailto:|tel:)~i', $trimmed)) {
                            $child->removeAttribute($name);
                        }
                    }
                }
            }
            self::sanitizeNode($child, $allowedTags, $allowedAttrs);
        }
    }
}

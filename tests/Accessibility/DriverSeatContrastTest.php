<?php
declare(strict_types=1);

use PHPUnit\Framework\TestCase;

/**
 * Accessibility test – verifies that the driver‑seat CSS uses a
 * background colour with sufficient contrast. The test inspects the
 * fallback colour defined in the `.seat--driver` rule.
 */
final class DriverSeatContrastTest extends TestCase
{
    private const CSS_FILE = __DIR__ . '/../../assets/css/admin-seats.css';
    private const EXPECTED_FALLBACK = '#003399';

    public function testDriverSeatBackgroundFallbackIsHighContrast(): void
    {
        $css = file_get_contents(self::CSS_FILE);
        $this->assertNotFalse($css, 'Unable to read admin-seats.css');

        // Locate the .seat--driver rule and capture the background-color value.
        $pattern = '/\.seat--driver\s*\{[^}]*background-color\s*:\s*([^;]+);/i';
        $this->assertMatchesRegularExpression(
            $pattern,
            $css,
            'The .seat--driver rule with a background-color declaration is missing.'
        );

        preg_match($pattern, $css, $matches);
        $raw = trim($matches[1]);

        // Resolve fallback colour if var() is used.
        if (strpos($raw, 'var(') === 0) {
            if (preg_match('/var\([^,]+,\s*(#[0-9a-fA-F]{3,6})\s*\)/', $raw, $varMatches)) {
                $actual = strtolower($varMatches[1]);
            } else {
                $actual = '';
            }
        } else {
            $actual = strtolower($raw);
        }

        $this->assertSame(
            self::EXPECTED_FALLBACK,
            $actual,
            "Driver‑seat background fallback should be '" . self::EXPECTED_FALLBACK . "' for sufficient contrast."
        );
    }
}

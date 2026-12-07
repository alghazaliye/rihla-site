<?php
use PHPUnit\Framework\TestCase;

class DriverSeatCssTest extends TestCase
{
    /**
     * Helper to strip CSS comments.
     */
    private function stripComments(string $css): string
    {
        return preg_replace('/\/\*.*?\*\//s', '', $css);
    }

    /**
     * Count the occurrences of the driver seat selector definition.
     */
    private function countDriverSeatDefinitions(string $css): int
    {
        // After stripping comments, count occurrences of the selector followed by
        // either a comma (for the combined selector) or an opening brace.
        $pattern = '/\\.seat\\.driver\\s*(?:[,{])/';
        preg_match_all($pattern, $css, $matches);
        return count($matches[0]);
    }

    public function testDriverSeatCssIsDefinedOnlyOnceAcrossStylesheets()
    {
        $adminCssPath = __DIR__ . '/../assets/css/admin-seats.css';
        $publicCssPath = __DIR__ . '/../assets/css/bus-features.css';

        $this->assertFileExists($adminCssPath, 'Admin seats CSS file missing');
        $this->assertFileExists($publicCssPath, 'Public bus‑features CSS file missing');

        $adminCss = $this->stripComments(file_get_contents($adminCssPath));
        $publicCss = $this->stripComments(file_get_contents($publicCssPath));

        $totalDefinitions = $this->countDriverSeatDefinitions($adminCss) + $this->countDriverSeatDefinitions($publicCss);

        $this->assertEquals(
            1,
            $totalDefinitions,
            'Driver seat CSS rule should be defined exactly once across admin‑seats.css and bus‑features.css.'
        );
    }
}

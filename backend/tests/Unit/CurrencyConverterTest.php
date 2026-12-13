<?php

namespace Tests\Unit;

use App\Services\CurrencyConverter;
use Tests\TestCase;

class CurrencyConverterTest extends TestCase
{
    public function test_converts_usd_to_khr_rounded_to_nearest_hundred(): void
    {
        $converter = new CurrencyConverter;

        $this->assertSame(59000, $converter->usdToKhr(14.40, 4100.0, 100));
        $this->assertSame(32800, $converter->usdToKhr(8.00, 4100.0, 100));
        $this->assertSame(41000, $converter->usdToKhr(10.00, 4100.0, 100));
        $this->assertSame(20500, $converter->usdToKhr(5.00, 4100.0, 100));
    }
}

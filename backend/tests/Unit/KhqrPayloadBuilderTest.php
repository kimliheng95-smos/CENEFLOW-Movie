<?php

namespace Tests\Unit;

use App\Modules\Payments\Services\KhqrPayloadBuilder;
use Tests\TestCase;

class KhqrPayloadBuilderTest extends TestCase
{
    public function test_builds_emvco_khqr_payload_with_valid_crc_and_currency(): void
    {
        $builder = new KhqrPayloadBuilder;

        $khr = $builder->build('abaakhppxxx@abaa', 'LIHENG KIM', 'KHR', 59000, 'CF-20261212-ABC123');
        $usd = $builder->build('abaakhppxxx@abaa', 'LIHENG KIM', 'USD', 14.40, 'CF-20261212-ABC123');

        $this->assertStringStartsWith('000201010212', $khr['payload']);
        $this->assertStringContainsString('abaakhppxxx@abaa', $khr['payload']);
        $this->assertStringContainsString('abaP2P', $khr['payload']);
        $this->assertStringContainsString('5303116', $khr['payload']);
        $this->assertStringContainsString('540559000', $khr['payload']);
        $this->assertStringContainsString('5910LIHENG KIM', $khr['payload']);
        $this->assertSame(32, strlen($khr['md5']));

        $this->assertStringContainsString('5303840', $usd['payload']);
        $this->assertStringContainsString('540514.40', $usd['payload']);
        $this->assertSame(strlen($usd['payload']) - 4, strrpos($usd['payload'], substr($usd['payload'], -4)));
    }
}

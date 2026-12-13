<?php

namespace App\Modules\Payments\DTOs;

class KhqrChargeResult
{
    public function __construct(
        public readonly string $provider,
        public readonly string $providerReference,
        public readonly string $khqrPayload,
        public readonly string $khqrMd5,
    ) {}
}

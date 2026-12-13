<?php

namespace App\Modules\Payments\DTOs;

class PaymentVerificationResult
{
    public function __construct(
        public readonly string $status,
        public readonly ?string $providerReference = null,
        public readonly ?float $verifiedAmount = null,
        public readonly ?string $verifiedCurrency = null,
        public readonly ?string $failureReason = null,
    ) {}
}

<?php

namespace App\Modules\Payments\DTOs;

class WebhookVerificationResult
{
    public function __construct(
        public readonly bool $signatureValid,
        public readonly ?string $externalEventId,
        public readonly ?string $providerReference,
        public readonly ?string $khqrMd5,
        public readonly string $status,
        public readonly ?float $amount = null,
        public readonly ?string $currency = null,
    ) {}
}

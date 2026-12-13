<?php

namespace App\Modules\Payments\Contracts;

use App\Models\Booking;
use App\Models\Payment;
use App\Modules\Payments\DTOs\KhqrChargeResult;
use App\Modules\Payments\DTOs\PaymentVerificationResult;
use App\Modules\Payments\DTOs\WebhookVerificationResult;
use Illuminate\Http\Request;

interface PaymentGatewayInterface
{
    public function providerName(): string;

    public function createQrCharge(Booking $booking, float $amount, string $currency, string $reference): KhqrChargeResult;

    public function queryTransactionStatus(Payment $payment): PaymentVerificationResult;

    public function verifyAndParseWebhook(Request $request): WebhookVerificationResult;
}

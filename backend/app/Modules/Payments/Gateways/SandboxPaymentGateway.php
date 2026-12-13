<?php

namespace App\Modules\Payments\Gateways;

use App\Models\Booking;
use App\Models\Payment;
use App\Modules\Payments\Contracts\PaymentGatewayInterface;
use App\Modules\Payments\DTOs\KhqrChargeResult;
use App\Modules\Payments\DTOs\PaymentVerificationResult;
use App\Modules\Payments\DTOs\WebhookVerificationResult;
use App\Modules\Payments\Services\KhqrPayloadBuilder;
use Illuminate\Http\Request;

class SandboxPaymentGateway implements PaymentGatewayInterface
{
    public function __construct(private readonly KhqrPayloadBuilder $khqrBuilder) {}

    public function providerName(): string
    {
        return 'SANDBOX';
    }

    public function createQrCharge(Booking $booking, float $amount, string $currency, string $reference): KhqrChargeResult
    {
        $khqr = $this->khqrBuilder->build(
            merchantAccountId: (string) config('cineflow.payment.bakong_merchant_id', 'abaakhppxxx@abaa'),
            merchantName: (string) config('cineflow.payment.bakong_merchant_name', 'LIHENG KIM'),
            currency: $currency,
            amount: $amount,
            billNumber: $booking->booking_code,
            city: (string) config('cineflow.payment.bakong_merchant_city', 'Phnom Penh'),
        );

        return new KhqrChargeResult(
            provider: $this->providerName(),
            providerReference: $reference,
            khqrPayload: $khqr['payload'],
            khqrMd5: $khqr['md5'],
        );
    }

    public function queryTransactionStatus(Payment $payment): PaymentVerificationResult
    {
        return new PaymentVerificationResult(
            status: $payment->status,
            providerReference: $payment->transaction_ref,
            verifiedAmount: $payment->amount,
            verifiedCurrency: $payment->currency,
        );
    }

    public function verifyAndParseWebhook(Request $request): WebhookVerificationResult
    {
        $secret = (string) config('cineflow.payment.bakong_webhook_secret');
        $signature = (string) $request->header('X-Cineflow-Signature', '');
        $rawBody = $request->getContent();
        $expected = hash_hmac('sha256', $rawBody, $secret);
        $valid = $secret !== '' && hash_equals($expected, $signature);

        return new WebhookVerificationResult(
            signatureValid: $valid,
            externalEventId: $request->input('event_id'),
            providerReference: $request->input('provider_reference'),
            khqrMd5: $request->input('khqr_md5'),
            status: strtoupper((string) $request->input('status', 'PENDING')),
            amount: $request->filled('amount') ? (float) $request->input('amount') : null,
            currency: $request->input('currency'),
        );
    }
}

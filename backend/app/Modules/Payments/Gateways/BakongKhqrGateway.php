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
use Illuminate\Support\Facades\Http;

class BakongKhqrGateway implements PaymentGatewayInterface
{
    public function __construct(private readonly KhqrPayloadBuilder $khqrBuilder) {}

    public function providerName(): string
    {
        return 'BAKONG_KHQR';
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
        $token = env('BAKONG_API_TOKEN');
        $baseUrl = rtrim((string) env('BAKONG_API_URL', 'https://api-bakong.nbc.gov.kh/v1'), '/');

        if (empty($token) || empty($payment->khqr_md5)) {
            return new PaymentVerificationResult(status: $payment->status);
        }

        $response = Http::withToken($token)
            ->timeout(8)
            ->post("{$baseUrl}/check_transaction_by_md5", [
                'md5' => $payment->khqr_md5,
            ]);

        if (! $response->successful()) {
            return new PaymentVerificationResult(status: $payment->status);
        }

        $body = $response->json();
        if (($body['responseCode'] ?? null) === 0 && ! empty($body['data'])) {
            return new PaymentVerificationResult(
                status: 'PAID',
                providerReference: (string) ($body['data']['hash'] ?? $payment->transaction_ref),
                verifiedAmount: isset($body['data']['amount']) ? (float) $body['data']['amount'] : $payment->amount,
                verifiedCurrency: (string) ($body['data']['currency'] ?? $payment->currency),
            );
        }

        return new PaymentVerificationResult(status: 'PENDING');
    }

    public function verifyAndParseWebhook(Request $request): WebhookVerificationResult
    {
        $secret = (string) config('cineflow.payment.bakong_webhook_secret');
        $signature = (string) $request->header('X-Webhook-Signature', '');
        $expected = hash_hmac('sha256', $request->getContent(), $secret);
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

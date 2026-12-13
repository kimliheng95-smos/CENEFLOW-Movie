<?php

namespace App\Modules\Payments\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Modules\Payments\Services\PaymentVerificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WebhookController extends Controller
{
    public function __construct(private readonly PaymentVerificationService $paymentService) {}

    public function handle(Request $request, string $provider): JsonResponse
    {
        $result = $this->paymentService->processWebhook($provider, $request);

        return ApiResponse::success([
            'already_processed' => $result['already_processed'],
            'payment_uuid' => $result['payment_uuid'] ?? $result['payment']?->uuid ?? null,
        ], 'Webhook processed.');
    }
}

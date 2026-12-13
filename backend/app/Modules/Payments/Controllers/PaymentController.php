<?php

namespace App\Modules\Payments\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Payment;
use App\Modules\Payments\Resources\PaymentResource;
use App\Modules\Payments\Services\PaymentVerificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PaymentController extends Controller
{
    public function __construct(private readonly PaymentVerificationService $paymentService) {}

    public function status(Request $request, string $paymentUuid): JsonResponse
    {
        $payment = Payment::query()->where('uuid', $paymentUuid)->firstOrFail();

        if ((int) $payment->user_id !== (int) $request->user()->id && ! $request->user()->isSuperAdmin()) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        $synced = $this->paymentService->checkAndSyncPaymentStatus($payment);

        return ApiResponse::success(new PaymentResource($synced));
    }

    public function sandboxSimulate(Request $request, string $paymentUuid): JsonResponse
    {
        $payment = Payment::query()->where('uuid', $paymentUuid)->firstOrFail();

        if ((int) $payment->user_id !== (int) $request->user()->id && ! $request->user()->isSuperAdmin()) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        $data = $request->validate([
            'outcome' => ['required', 'in:PAID,FAILED,EXPIRED'],
        ]);

        $updated = $this->paymentService->simulateSandbox($payment, $data['outcome']);

        return ApiResponse::success(new PaymentResource($updated), "Sandbox payment simulated as {$data['outcome']}.");
    }
}

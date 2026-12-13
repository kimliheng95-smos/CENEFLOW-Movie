<?php

namespace App\Modules\Payments\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Payment;
use App\Modules\Payments\Resources\PaymentResource;
use App\Modules\Payments\Services\PaymentVerificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminPaymentController extends Controller
{
    public function __construct(private readonly PaymentVerificationService $paymentService) {}

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = Payment::query()
            ->with(['user:id,full_name,email,phone', 'booking:id,booking_code,status', 'booking.ticket:id,booking_id,ticket_code'])
            ->orderByDesc('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        } elseif ($request->filled('cinema_branch_id')) {
            $query->where('branch_id', (int) $request->query('cinema_branch_id'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        $paginator = $query->paginate(20);

        return ApiResponse::paginated($paginator, PaymentResource::collection($paginator));
    }

    public function reconcile(Request $request, string $paymentUuid): JsonResponse
    {
        $payment = Payment::query()->where('uuid', $paymentUuid)->firstOrFail();
        $data = $request->validate([
            'note' => ['nullable', 'string', 'max:255'],
        ]);

        $synced = $this->paymentService->reconcile($request->user(), $payment, $data['note'] ?? null);

        return ApiResponse::success(new PaymentResource($synced), 'Payment reconciled.');
    }

    public function refund(Request $request, string $paymentUuid): JsonResponse
    {
        $payment = Payment::query()->where('uuid', $paymentUuid)->firstOrFail();
        $data = $request->validate([
            'reason' => ['required', 'string', 'min:3', 'max:255'],
        ]);

        $refunded = $this->paymentService->refund($request->user(), $payment, $data['reason']);

        return ApiResponse::success(new PaymentResource($refunded), 'Payment refunded and tickets voided.');
    }
}

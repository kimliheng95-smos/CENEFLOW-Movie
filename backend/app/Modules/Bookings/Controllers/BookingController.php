<?php

namespace App\Modules\Bookings\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Models\SeatHold;
use App\Modules\Bookings\Requests\CreateBookingRequest;
use App\Modules\Bookings\Resources\BookingResource;
use App\Modules\Bookings\Services\BookingService;
use App\Modules\Payments\Resources\PaymentResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class BookingController extends Controller
{
    public function __construct(private readonly BookingService $bookingService) {}

    public function index(Request $request): JsonResponse
    {
        $paginator = Booking::query()
            ->with(['bookingSeats', 'showtime.movie', 'showtime.theater', 'showtime.branch', 'payments', 'ticket'])
            ->where('user_id', $request->user()->id)
            ->orderByDesc('id')
            ->paginate(20);

        return ApiResponse::paginated($paginator, BookingResource::collection($paginator));
    }

    public function show(Request $request, string $bookingCode): JsonResponse
    {
        $booking = Booking::query()->where('booking_code', $bookingCode)->firstOrFail();

        if ((int) $booking->user_id !== (int) $request->user()->id && ! $request->user()->isSuperAdmin()) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        return ApiResponse::success(new BookingResource($booking));
    }

    public function validatePromo(Request $request): JsonResponse
    {
        $data = $request->validate([
            'hold_uuid' => ['required', 'uuid'],
            'promo_code' => ['required', 'string', 'max:40'],
        ]);

        $hold = SeatHold::query()->where('uuid', $data['hold_uuid'])->firstOrFail();
        if ((int) $hold->user_id !== (int) $request->user()->id) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        $subtotalUsd = (float) \App\Models\ShowtimeSeat::query()
            ->where('showtime_id', $hold->showtime_id)
            ->whereIn('seat_id', $hold->seat_ids)
            ->sum('price_usd');

        $promo = $this->bookingService->validatePromotion($request->user(), $subtotalUsd, $data['promo_code']);

        return ApiResponse::success([
            'promo_code' => $promo['promotion']->code,
            'subtotal_usd' => number_format($subtotalUsd, 2, '.', ''),
            'discount_usd' => number_format($promo['discount_usd'], 2, '.', ''),
            'total_usd' => number_format(max(0, $subtotalUsd - $promo['discount_usd']), 2, '.', ''),
        ], 'Promotion code applied.');
    }

    public function store(CreateBookingRequest $request): JsonResponse
    {
        $data = $request->validated();
        $idempotencyKey = trim((string) $request->header('Idempotency-Key', ''));
        if ($idempotencyKey === '') {
            $idempotencyKey = 'auto_'.(string) Str::uuid();
        }

        $result = $this->bookingService->createFromHold(
            user: $request->user(),
            holdUuid: $data['hold_uuid'],
            currency: $data['currency'],
            promoCode: $data['promo_code'] ?? null,
            idempotencyKey: $idempotencyKey,
        );

        return ApiResponse::created([
            'booking' => new BookingResource($result['booking']),
            'payment' => new PaymentResource($result['payment']),
        ], 'Booking created. Complete KHQR payment before hold expires.');
    }

    public function cancel(Request $request, string $bookingCode): JsonResponse
    {
        $booking = Booking::query()->where('booking_code', $bookingCode)->firstOrFail();
        $cancelled = $this->bookingService->cancelPendingBooking($request->user(), $booking);

        return ApiResponse::success(new BookingResource($cancelled), 'Booking cancelled and seats released.');
    }
}

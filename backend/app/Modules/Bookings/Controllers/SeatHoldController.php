<?php

namespace App\Modules\Bookings\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Modules\Bookings\Requests\CreateSeatHoldRequest;
use App\Modules\Bookings\Services\SeatHoldService;
use App\Services\CurrencyConverter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SeatHoldController extends Controller
{
    public function __construct(
        private readonly SeatHoldService $seatHoldService,
        private readonly CurrencyConverter $currencyConverter,
    ) {}

    public function store(CreateSeatHoldRequest $request): JsonResponse
    {
        $data = $request->validated();
        $result = $this->seatHoldService->holdSeats(
            user: $request->user(),
            showtimeId: (int) $data['showtime_id'],
            seatIds: $data['seat_ids'],
        );

        $hold = $result['hold'];
        $seats = $result['seats'];
        $subtotalUsd = round((float) $seats->sum('price_usd'), 2);

        return ApiResponse::created([
            'hold_uuid' => $hold->uuid,
            'showtime_id' => $hold->showtime_id,
            'seats' => $seats->map(fn ($ss) => [
                'seat_id' => $ss->seat_id,
                'seat_code' => $ss->seat->seat_code,
                'seat_type' => $ss->seat_type,
                'price_usd' => number_format((float) $ss->price_usd, 2, '.', ''),
            ])->values()->all(),
            'subtotal_usd' => number_format($subtotalUsd, 2, '.', ''),
            'subtotal_khr' => $this->currencyConverter->usdToKhr($subtotalUsd),
            'expires_at' => $hold->expires_at->utc()->toIso8601String(),
            'ttl_seconds' => $result['ttl_seconds'],
        ], 'Seats held for 5 minutes.');
    }

    public function destroy(Request $request, string $holdUuid): JsonResponse
    {
        $this->seatHoldService->releaseHold($request->user(), $holdUuid);

        return ApiResponse::success(null, 'Seat hold released.');
    }
}

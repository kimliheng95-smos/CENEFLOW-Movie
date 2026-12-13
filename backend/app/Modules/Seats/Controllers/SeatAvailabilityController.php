<?php

namespace App\Modules\Seats\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Showtime;
use App\Modules\Seats\Requests\BlockShowtimeSeatsRequest;
use App\Modules\Seats\Resources\ShowtimeSeatResource;
use App\Modules\Seats\Services\SeatAvailabilityService;
use Illuminate\Http\JsonResponse;

class SeatAvailabilityController extends Controller
{
    public function __construct(private readonly SeatAvailabilityService $seatService) {}

    public function show(Showtime $showtime): JsonResponse
    {
        $map = $this->seatService->getSeatMap($showtime);

        return ApiResponse::success([
            'showtime' => $map['showtime'],
            'theater' => $map['theater'],
            'currency' => $map['currency'],
            'seats' => ShowtimeSeatResource::collection($map['seats']),
        ]);
    }

    public function block(BlockShowtimeSeatsRequest $request, Showtime $showtime): JsonResponse
    {
        $data = $request->validated();
        $count = $this->seatService->blockSeats($request->user(), $showtime, $data['seat_ids'], $data['reason'] ?? null);

        return ApiResponse::success(['blocked_count' => $count], 'Seats blocked successfully.');
    }

    public function unblock(BlockShowtimeSeatsRequest $request, Showtime $showtime): JsonResponse
    {
        $data = $request->validated();
        $count = $this->seatService->unblockSeats($request->user(), $showtime, $data['seat_ids']);

        return ApiResponse::success(['unblocked_count' => $count], 'Seats unblocked successfully.');
    }
}

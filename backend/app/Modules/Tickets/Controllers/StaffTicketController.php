<?php

namespace App\Modules\Tickets\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\TicketScan;
use App\Modules\Tickets\Resources\TicketResource;
use App\Modules\Tickets\Resources\TicketScanResource;
use App\Modules\Tickets\Services\TicketCheckInService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class StaffTicketController extends Controller
{
    public function __construct(private readonly TicketCheckInService $checkInService) {}

    public function validateQr(Request $request): JsonResponse
    {
        $data = $request->validate([
            'qr_payload' => ['required', 'string', 'max:300'],
            'device_info' => ['nullable', 'string', 'max:255'],
        ]);

        $ticket = $this->checkInService->validateAndCheckIn(
            staff: $request->user(),
            qrPayload: $data['qr_payload'],
            deviceInfo: $data['device_info'] ?? null,
        );

        return ApiResponse::success([
            'ticket_code' => $ticket->ticket_code,
            'status' => $ticket->status,
            'checked_in_at' => $ticket->checked_in_at?->utc()->toIso8601String(),
            'movie_title' => $ticket->showtime?->movie?->title,
            'theater_name' => $ticket->showtime?->theater?->name,
            'seats' => $ticket->seat_labels,
            'customer_name' => $ticket->booking?->user?->full_name,
            'ticket' => new TicketResource($ticket),
        ], 'Ticket valid. Entry approved.');
    }

    public function scans(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = TicketScan::query()->with('ticket:id,ticket_code,seat_labels')->orderByDesc('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        }

        $paginator = $query->paginate(30);

        return ApiResponse::paginated($paginator, TicketScanResource::collection($paginator));
    }
}

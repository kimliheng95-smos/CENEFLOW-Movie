<?php

namespace App\Modules\Tickets\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Ticket;
use App\Modules\Tickets\Resources\TicketResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TicketController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $paginator = Ticket::query()
            ->with(['showtime.movie', 'showtime.theater', 'showtime.branch', 'booking'])
            ->where('user_id', $request->user()->id)
            ->orderByDesc('id')
            ->paginate(20);

        return ApiResponse::paginated($paginator, TicketResource::collection($paginator));
    }

    public function show(Request $request, string $ticketCode): JsonResponse
    {
        $ticket = Ticket::query()
            ->with(['showtime.movie', 'showtime.theater', 'showtime.branch', 'booking.user'])
            ->where('ticket_code', $ticketCode)
            ->firstOrFail();

        if ((int) $ticket->user_id !== (int) $request->user()->id && ! $request->user()->isSuperAdmin()) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        return ApiResponse::success(new TicketResource($ticket));
    }
}

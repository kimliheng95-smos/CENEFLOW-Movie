<?php

namespace App\Modules\Tickets\Resources;

use App\Modules\Tickets\Services\TicketIssuanceService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TicketResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $this->loadMissing(['showtime.movie', 'showtime.theater', 'showtime.branch', 'booking.user']);
        $qrPayload = app(TicketIssuanceService::class)->buildQrPayload($this->resource);

        return [
            'id' => $this->id,
            'ticket_code' => $this->ticket_code,
            'booking_code' => $this->booking?->booking_code,
            'status' => $this->status,
            'seats' => $this->seat_labels,
            'qr_payload' => $qrPayload,
            'issued_at' => $this->created_at?->utc()->toIso8601String(),
            'checked_in_at' => $this->checked_in_at?->utc()->toIso8601String(),
            'customer_name' => $this->booking?->user?->full_name,
            'showtime' => $this->showtime ? [
                'id' => $this->showtime->id,
                'starts_at_utc' => $this->showtime->starts_at?->utc()->toIso8601String(),
                'starts_at_local' => $this->showtime->starts_at?->copy()->timezone(config('cineflow.display_timezone', 'Asia/Phnom_Penh'))->toIso8601String(),
                'movie_title' => $this->showtime->movie?->title,
                'poster_url' => $this->showtime->movie?->poster_url,
                'theater_name' => $this->showtime->theater?->name,
                'screen_type' => $this->showtime->theater?->screen_type,
                'branch_name' => $this->showtime->branch?->name,
                'branch_address' => $this->showtime->branch?->address,
            ] : null,
        ];
    }
}

<?php

namespace App\Modules\Tickets\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TicketScanResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'ticket_id' => $this->ticket_id,
            'scanned_token_hash' => $this->qr_hash,
            'scanned_by_user_id' => $this->scanned_by,
            'cinema_branch_id' => $this->branch_id,
            'scan_result' => $this->result,
            'device_info' => $this->device_info,
            'scanned_at' => $this->scanned_at?->utc()->toIso8601String(),
            'ticket' => $this->whenLoaded('ticket', fn () => $this->ticket ? [
                'id' => $this->ticket->id,
                'ticket_code' => $this->ticket->ticket_code,
                'seat_labels_summary' => $this->ticket->seat_labels,
            ] : null),
        ];
    }
}

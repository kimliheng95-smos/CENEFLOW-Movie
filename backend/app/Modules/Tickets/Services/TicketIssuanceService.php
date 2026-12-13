<?php

namespace App\Modules\Tickets\Services;

use App\Models\Booking;
use App\Models\Ticket;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Str;

class TicketIssuanceService
{
    public function issueForBooking(Booking $booking): Ticket
    {
        $existing = Ticket::query()->where('booking_id', $booking->id)->first();
        if ($existing) {
            return $existing;
        }

        $booking->loadMissing('bookingSeats');
        $seatSummary = $booking->bookingSeats
            ->pluck('seat_code')
            ->sort()
            ->implode(', ');

        $rawToken = bin2hex(random_bytes(32));
        $ticketCode = $this->generateTicketCode();

        return Ticket::query()->create([
            'ticket_code' => $ticketCode,
            'booking_id' => $booking->id,
            'user_id' => $booking->user_id,
            'showtime_id' => $booking->showtime_id,
            'branch_id' => $booking->branch_id,
            'qr_hash' => hash('sha256', $rawToken),
            'qr_token' => Crypt::encryptString($rawToken),
            'seat_labels' => $seatSummary,
            'status' => 'ACTIVE',
        ]);
    }

    public function buildQrPayload(Ticket $ticket): ?string
    {
        if (! $ticket->qr_token) {
            return null;
        }

        $rawToken = Crypt::decryptString($ticket->qr_token);

        return "CF1:{$ticket->ticket_code}:{$rawToken}";
    }

    private function generateTicketCode(): string
    {
        do {
            $code = 'TKT-'.strtoupper(Str::random(8));
        } while (Ticket::query()->where('ticket_code', $code)->exists());

        return $code;
    }
}

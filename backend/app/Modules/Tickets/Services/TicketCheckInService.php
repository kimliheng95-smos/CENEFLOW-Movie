<?php

namespace App\Modules\Tickets\Services;

use App\Exceptions\DomainException;
use App\Models\Setting;
use App\Models\Ticket;
use App\Models\TicketScan;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class TicketCheckInService
{
    public function validateAndCheckIn(User $staff, string $qrPayload, ?string $deviceInfo = null): Ticket
    {
        $rawToken = $this->extractToken($qrPayload);
        $tokenHash = hash('sha256', $rawToken);
        $now = now('UTC');

        $outcome = DB::transaction(function () use ($staff, $tokenHash, $now, $deviceInfo) {
            $ticket = Ticket::query()
                ->with(['booking', 'showtime.movie', 'showtime.theater', 'booking.user'])
                ->where('qr_hash', $tokenHash)
                ->lockForUpdate()
                ->first();

            if (! $ticket) {
                return [
                    'ok' => false,
                    'ticket_id' => null,
                    'branch_id' => $staff->branch_id ?? 1,
                    'result' => 'INVALID',
                    'error_code' => 'TICKET_INVALID',
                    'status' => 404,
                    'message' => 'Invalid QR ticket.',
                ];
            }

            if (! $staff->canAccessBranch($ticket->branch_id)) {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $staff->branch_id ?? $ticket->branch_id,
                    'result' => 'WRONG_BRANCH',
                    'error_code' => 'BRANCH_FORBIDDEN',
                    'status' => 403,
                    'message' => 'This ticket belongs to another cinema branch.',
                ];
            }

            if ($ticket->booking?->status !== 'CONFIRMED') {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $ticket->branch_id,
                    'result' => 'UNPAID',
                    'error_code' => 'BOOKING_NOT_CONFIRMED',
                    'status' => 422,
                    'message' => 'Booking is not confirmed or paid.',
                ];
            }

            if ($ticket->status === 'USED') {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $ticket->branch_id,
                    'result' => 'ALREADY_USED',
                    'error_code' => 'TICKET_ALREADY_USED',
                    'status' => 409,
                    'message' => 'Ticket has already been used for check-in.',
                    'errors' => [
                        'checked_in_at' => $ticket->checked_in_at?->utc()->toIso8601String(),
                    ],
                ];
            }

            if ($ticket->status === 'VOID') {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $ticket->branch_id,
                    'result' => 'VOID',
                    'error_code' => 'TICKET_VOID',
                    'status' => 422,
                    'message' => 'This ticket has been voided or refunded.',
                ];
            }

            if ($ticket->status === 'EXPIRED' || $ticket->showtime->ends_at->lt($now)) {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $ticket->branch_id,
                    'result' => 'EXPIRED',
                    'error_code' => 'TICKET_EXPIRED',
                    'status' => 422,
                    'message' => 'Showtime has already ended.',
                ];
            }

            $openMinutes = (int) Setting::getValue(
                'checkin_open_minutes_before',
                config('cineflow.ticket.checkin_open_minutes_before', 60)
            );
            $windowStart = $ticket->showtime->starts_at->copy()->subMinutes($openMinutes);
            if ($now->lt($windowStart)) {
                return [
                    'ok' => false,
                    'ticket_id' => $ticket->id,
                    'branch_id' => $ticket->branch_id,
                    'result' => 'OUTSIDE_WINDOW',
                    'error_code' => 'CHECKIN_NOT_OPEN',
                    'status' => 422,
                    'message' => "Check-in opens {$openMinutes} minutes before showtime.",
                ];
            }

            $ticket->forceFill([
                'status' => 'USED',
                'checked_in_at' => $now,
            ])->save();

            TicketScan::query()->create([
                'ticket_id' => $ticket->id,
                'qr_hash' => $tokenHash,
                'scanned_by' => $staff->id,
                'branch_id' => $ticket->branch_id,
                'result' => 'SUCCESS',
                'device_info' => $deviceInfo,
                'scanned_at' => $now,
            ]);

            return [
                'ok' => true,
                'ticket' => $ticket->fresh(['booking.user', 'showtime.movie', 'showtime.theater', 'showtime.branch']),
            ];
        });

        if (! $outcome['ok']) {
            TicketScan::query()->create([
                'ticket_id' => $outcome['ticket_id'],
                'qr_hash' => $tokenHash,
                'scanned_by' => $staff->id,
                'branch_id' => $outcome['branch_id'],
                'result' => $outcome['result'],
                'device_info' => $deviceInfo,
                'scanned_at' => $now,
            ]);

            throw new DomainException(
                $outcome['message'],
                $outcome['error_code'],
                $outcome['status'],
                $outcome['errors'] ?? [],
            );
        }

        return $outcome['ticket'];
    }

    private function extractToken(string $qrPayload): string
    {
        $trimmed = trim($qrPayload);
        if (str_starts_with($trimmed, 'CF1:')) {
            $parts = explode(':', $trimmed, 3);

            return $parts[2] ?? '';
        }

        return $trimmed;
    }
}

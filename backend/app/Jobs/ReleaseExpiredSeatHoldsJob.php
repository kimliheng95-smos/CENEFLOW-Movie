<?php

namespace App\Jobs;

use App\Events\SeatStatusUpdated;
use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Payment;
use App\Models\SeatHold;
use App\Models\ShowtimeSeat;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;

class ReleaseExpiredSeatHoldsJob implements ShouldQueue
{
    use Queueable;

    public function handle(): int
    {
        $now = now('UTC');
        $releasedCount = 0;

        $expiredHolds = SeatHold::query()
            ->where('status', 'ACTIVE')
            ->where('expires_at', '<=', $now)
            ->orderBy('id')
            ->get();

        foreach ($expiredHolds as $hold) {
            $released = DB::transaction(function () use ($hold, $now) {
                $lockedHold = SeatHold::query()
                    ->where('id', $hold->id)
                    ->where('status', 'ACTIVE')
                    ->lockForUpdate()
                    ->first();

                if (! $lockedHold) {
                    return false;
                }

                $seatIds = collect($lockedHold->seat_ids)->map(fn ($id) => (int) $id)->sort()->values()->all();

                $lockedSeats = ShowtimeSeat::query()
                    ->where('showtime_id', $lockedHold->showtime_id)
                    ->whereIn('seat_id', $seatIds)
                    ->where('status', 'HELD')
                    ->where('held_by', $lockedHold->user_id)
                    ->orderBy('id')
                    ->lockForUpdate()
                    ->get(['id']);

                if ($lockedSeats->isNotEmpty()) {
                    ShowtimeSeat::query()
                        ->whereIn('id', $lockedSeats->pluck('id'))
                        ->update([
                            'status' => 'AVAILABLE',
                            'held_by' => null,
                            'held_until' => null,
                            'updated_at' => $now,
                        ]);
                }

                $lockedHold->update([
                    'status' => 'EXPIRED',
                    'released_at' => $now,
                ]);

                $pendingBookings = Booking::query()
                    ->where('seat_hold_id', $lockedHold->id)
                    ->where('status', 'PENDING')
                    ->lockForUpdate()
                    ->get();

                foreach ($pendingBookings as $booking) {
                    $booking->update([
                        'status' => 'EXPIRED',
                        'cancelled_at' => $now,
                        'cancel_reason' => 'Seat hold expired before payment completion.',
                    ]);

                    BookingSeat::query()
                        ->where('booking_id', $booking->id)
                        ->where('status', 'PENDING')
                        ->update(['status' => 'EXPIRED', 'updated_at' => $now]);

                    Payment::query()
                        ->where('booking_id', $booking->id)
                        ->whereIn('status', ['INITIATED', 'PENDING'])
                        ->update(['status' => 'EXPIRED', 'updated_at' => $now]);
                }

                event(new SeatStatusUpdated($lockedHold->showtime_id, $seatIds, 'AVAILABLE'));

                return true;
            });

            if ($released) {
                $releasedCount++;
            }
        }

        // Also expire orphan CONVERTED holds whose PENDING bookings passed expires_at without payment
        $expiredPendingBookings = Booking::query()
            ->where('status', 'PENDING')
            ->whereNotNull('expires_at')
            ->where('expires_at', '<=', $now)
            ->orderBy('id')
            ->get();

        foreach ($expiredPendingBookings as $booking) {
            $released = DB::transaction(function () use ($booking, $now) {
                $lockedBooking = Booking::query()
                    ->where('id', $booking->id)
                    ->where('status', 'PENDING')
                    ->lockForUpdate()
                    ->first();

                if (! $lockedBooking) {
                    return false;
                }

                $seatIds = BookingSeat::query()
                    ->where('booking_id', $lockedBooking->id)
                    ->pluck('seat_id')
                    ->map(fn ($id) => (int) $id)
                    ->sort()
                    ->values()
                    ->all();

                $lockedSeats = ShowtimeSeat::query()
                    ->where('showtime_id', $lockedBooking->showtime_id)
                    ->whereIn('seat_id', $seatIds)
                    ->where('status', 'HELD')
                    ->orderBy('id')
                    ->lockForUpdate()
                    ->get(['id']);

                if ($lockedSeats->isNotEmpty()) {
                    ShowtimeSeat::query()
                        ->whereIn('id', $lockedSeats->pluck('id'))
                        ->update([
                            'status' => 'AVAILABLE',
                            'held_by' => null,
                            'held_until' => null,
                            'updated_at' => $now,
                        ]);
                }

                $lockedBooking->update([
                    'status' => 'EXPIRED',
                    'cancelled_at' => $now,
                    'cancel_reason' => 'Checkout window expired before payment verification.',
                ]);

                BookingSeat::query()
                    ->where('booking_id', $lockedBooking->id)
                    ->where('status', 'PENDING')
                    ->update(['status' => 'EXPIRED', 'updated_at' => $now]);

                Payment::query()
                    ->where('booking_id', $lockedBooking->id)
                    ->whereIn('status', ['INITIATED', 'PENDING'])
                    ->update(['status' => 'EXPIRED', 'updated_at' => $now]);

                event(new SeatStatusUpdated($lockedBooking->showtime_id, $seatIds, 'AVAILABLE'));

                return true;
            });

            if ($released) {
                $releasedCount++;
            }
        }

        return $releasedCount;
    }
}

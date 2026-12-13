<?php

namespace App\Modules\Bookings\Services;

use App\Events\SeatStatusUpdated;
use App\Exceptions\DomainException;
use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Payment;
use App\Models\SeatHold;
use App\Models\Setting;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class SeatHoldService
{
    public function holdSeats(User $user, int $showtimeId, array $seatIds): array
    {
        $maxSeats = (int) Setting::getValue('max_seats_per_booking', config('cineflow.booking.max_seats_per_booking', 8));
        $sortedSeatIds = collect($seatIds)->map(fn ($id) => (int) $id)->unique()->sort()->values()->all();

        if (count($sortedSeatIds) === 0 || count($sortedSeatIds) > $maxSeats) {
            throw new DomainException("You can hold between 1 and {$maxSeats} seats per booking.", 'INVALID_SEAT_COUNT', 422);
        }

        $showtime = Showtime::query()->findOrFail($showtimeId);
        $now = now('UTC');
        $cutoffMinutes = (int) Setting::getValue('booking_cutoff_minutes', config('cineflow.booking.booking_cutoff_minutes', 0));

        if ($showtime->status !== 'ON_SALE') {
            throw new DomainException('This showtime is not available for booking.', 'SHOWTIME_NOT_ON_SALE', 422);
        }

        if ($now->gte($showtime->starts_at->copy()->subMinutes($cutoffMinutes))) {
            throw new DomainException('Cannot book seats because the showtime has already started.', 'SHOWTIME_STARTED', 422);
        }

        $ttlSeconds = max(60, (int) Setting::getValue('seat_hold_ttl_seconds', config('cineflow.booking.hold_ttl_seconds', 300)));
        $expiresAt = $now->copy()->addSeconds($ttlSeconds);

        return DB::transaction(function () use ($user, $showtime, $sortedSeatIds, $now, $expiresAt, $ttlSeconds) {
            // Check prior active holds with a non-locking read first to avoid InnoDB gap locks on empty ranges
            $priorHoldIds = SeatHold::query()
                ->where('user_id', $user->id)
                ->where('showtime_id', $showtime->id)
                ->where('status', 'ACTIVE')
                ->pluck('id');

            $priorHolds = $priorHoldIds->isNotEmpty()
                ? SeatHold::query()->whereIn('id', $priorHoldIds)->lockForUpdate()->get()
                : collect();

            foreach ($priorHolds as $priorHold) {
                $oldSeatIds = collect($priorHold->seat_ids)->map(fn ($id) => (int) $id)->sort()->values()->all();
                $oldLocked = ShowtimeSeat::query()
                    ->where('showtime_id', $showtime->id)
                    ->whereIn('seat_id', $oldSeatIds)
                    ->where('status', 'HELD')
                    ->where('held_by', $user->id)
                    ->orderBy('id')
                    ->lockForUpdate()
                    ->get(['id']);

                if ($oldLocked->isNotEmpty()) {
                    ShowtimeSeat::query()
                        ->whereIn('id', $oldLocked->pluck('id'))
                        ->update([
                            'status' => 'AVAILABLE',
                            'held_by' => null,
                            'held_until' => null,
                            'updated_at' => $now,
                        ]);
                }

                $priorHold->update(['status' => 'RELEASED', 'released_at' => $now]);

                Booking::query()
                    ->where('seat_hold_id', $priorHold->id)
                    ->where('status', 'PENDING')
                    ->update(['status' => 'CANCELLED', 'cancelled_at' => $now, 'cancel_reason' => 'Replaced by newer seat hold.']);
            }

            // Lock requested showtime seats in deterministic primary-key order to avoid deadlocks
            $rows = ShowtimeSeat::query()
                ->with('seat')
                ->where('showtime_id', $showtime->id)
                ->whereIn('seat_id', $sortedSeatIds)
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            if ($rows->count() !== count($sortedSeatIds)) {
                throw new DomainException('One or more selected seats do not belong to this showtime.', 'SEAT_NOT_FOUND', 404);
            }

            $unavailable = $rows->filter(function (ShowtimeSeat $row) use ($now) {
                $isExpiredHold = $row->status === 'HELD' && $row->held_until !== null && $row->held_until->lte($now);

                return ! ($row->status === 'AVAILABLE' || $isExpiredHold);
            });

            if ($unavailable->isNotEmpty()) {
                throw new DomainException(
                    'One or more selected seats are already reserved.',
                    'SEAT_ALREADY_RESERVED',
                    409,
                    ['unavailable_seats' => $unavailable->map(fn (ShowtimeSeat $r) => $r->seat->seat_code)->values()->all()]
                );
            }

            foreach ($rows as $row) {
                $row->forceFill([
                    'status' => 'HELD',
                    'held_by' => $user->id,
                    'held_until' => $expiresAt,
                    'version' => $row->version + 1,
                ])->save();
            }

            $hold = SeatHold::query()->create([
                'uuid' => (string) Str::uuid(),
                'user_id' => $user->id,
                'showtime_id' => $showtime->id,
                'seat_ids' => $sortedSeatIds,
                'seat_count' => $rows->count(),
                'status' => 'ACTIVE',
                'expires_at' => $expiresAt,
            ]);

            event(new SeatStatusUpdated($showtime->id, $sortedSeatIds, 'HELD'));

            return [
                'hold' => $hold,
                'seats' => $rows,
                'ttl_seconds' => $ttlSeconds,
            ];
        }, 3);
    }

    public function releaseHold(User $user, string $holdUuid): void
    {
        $now = now('UTC');

        DB::transaction(function () use ($user, $holdUuid, $now) {
            $hold = SeatHold::query()->where('uuid', $holdUuid)->lockForUpdate()->firstOrFail();

            if ((int) $hold->user_id !== (int) $user->id && ! $user->isSuperAdmin()) {
                throw new DomainException('Forbidden.', 'FORBIDDEN', 403);
            }

            if ($hold->status !== 'ACTIVE') {
                return;
            }

            $seatIds = collect($hold->seat_ids)->map(fn ($id) => (int) $id)->sort()->values()->all();
            $lockedSeats = ShowtimeSeat::query()
                ->where('showtime_id', $hold->showtime_id)
                ->whereIn('seat_id', $seatIds)
                ->where('status', 'HELD')
                ->where('held_by', $hold->user_id)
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

            $hold->update(['status' => 'RELEASED', 'released_at' => $now]);

            $pendingBookings = Booking::query()->where('seat_hold_id', $hold->id)->where('status', 'PENDING')->get();
            foreach ($pendingBookings as $booking) {
                $booking->update(['status' => 'CANCELLED', 'cancelled_at' => $now, 'cancel_reason' => 'Hold released by customer.']);
                BookingSeat::query()->where('booking_id', $booking->id)->update(['status' => 'CANCELLED', 'updated_at' => $now]);
                Payment::query()->where('booking_id', $booking->id)->whereIn('status', ['INITIATED', 'PENDING'])->update(['status' => 'CANCELLED', 'updated_at' => $now]);
            }

            event(new SeatStatusUpdated($hold->showtime_id, $seatIds, 'AVAILABLE'));
        });
    }
}

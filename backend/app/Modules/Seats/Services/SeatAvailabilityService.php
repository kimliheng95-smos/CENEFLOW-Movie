<?php

namespace App\Modules\Seats\Services;

use App\Exceptions\DomainException;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\CurrencyConverter;
use Illuminate\Support\Facades\DB;

class SeatAvailabilityService
{
    public function __construct(
        private readonly CurrencyConverter $currencyConverter,
        private readonly AuditLogger $auditLogger,
    ) {}

    public function getSeatMap(Showtime $showtime): array
    {
        $showtime->load(['theater', 'movie', 'branch']);

        $seats = ShowtimeSeat::query()
            ->with('seat')
            ->where('showtime_id', $showtime->id)
            ->get()
            ->sortBy(fn (ShowtimeSeat $ss) => [$ss->seat->row_index, $ss->seat->col_index])
            ->values();

        return [
            'showtime' => [
                'id' => $showtime->id,
                'starts_at_utc' => $showtime->starts_at?->utc()->toIso8601String(),
                'starts_at_local' => $showtime->starts_at?->copy()->timezone(config('cineflow.display_timezone', 'Asia/Phnom_Penh'))->toIso8601String(),
                'status' => $showtime->status,
                'movie_title' => $showtime->movie->title,
                'branch_name' => $showtime->branch->name,
            ],
            'theater' => [
                'id' => $showtime->theater->id,
                'name' => $showtime->theater->name,
                'screen_type' => $showtime->theater->screen_type,
                'total_rows' => $showtime->theater->total_rows,
                'total_cols' => $showtime->theater->total_cols,
            ],
            'currency' => [
                'usd_to_khr_rate' => $this->currencyConverter->exchangeRate(),
            ],
            'seats' => $seats,
        ];
    }

    public function blockSeats(User $actor, Showtime $showtime, array $seatIds, ?string $reason): int
    {
        if (! $actor->canAccessBranch($showtime->branch_id)) {
            throw new DomainException('Cannot block seats in another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        return DB::transaction(function () use ($actor, $showtime, $seatIds, $reason) {
            $sortedIds = collect($seatIds)->unique()->sort()->values()->all();

            $rows = ShowtimeSeat::query()
                ->with('seat')
                ->where('showtime_id', $showtime->id)
                ->whereIn('seat_id', $sortedIds)
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            if ($rows->count() !== count($sortedIds)) {
                throw new DomainException('One or more requested seats do not belong to this showtime.', 'SEAT_NOT_FOUND', 404);
            }

            $nonAvailable = $rows->filter(function (ShowtimeSeat $row) {
                $expiredHold = $row->status === 'HELD' && $row->held_until !== null && $row->held_until->lte(now('UTC'));

                return ! ($row->status === 'AVAILABLE' || $expiredHold);
            });

            if ($nonAvailable->isNotEmpty()) {
                throw new DomainException(
                    'Only available seats can be blocked.',
                    'SEAT_ALREADY_RESERVED',
                    409,
                    ['unavailable_seats' => $nonAvailable->map(fn ($r) => $r->seat->seat_code)->values()->all()]
                );
            }

            $count = ShowtimeSeat::query()
                ->whereIn('id', $rows->pluck('id'))
                ->update([
                    'status' => 'BLOCKED',
                    'held_by' => null,
                    'held_until' => null,
                    'blocked_reason' => $reason ?? 'Admin blocked',
                    'updated_at' => now('UTC'),
                ]);

            $this->auditLogger->log(
                action: 'showtime_seats.blocked',
                entityType: 'showtimes',
                entityId: $showtime->id,
                newValues: ['seat_ids' => $sortedIds, 'reason' => $reason],
                branchId: $showtime->branch_id,
                actor: $actor,
            );

            return $count;
        });
    }

    public function unblockSeats(User $actor, Showtime $showtime, array $seatIds): int
    {
        if (! $actor->canAccessBranch($showtime->branch_id)) {
            throw new DomainException('Cannot unblock seats in another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        return DB::transaction(function () use ($actor, $showtime, $seatIds) {
            $sortedIds = collect($seatIds)->unique()->sort()->values()->all();

            $count = ShowtimeSeat::query()
                ->where('showtime_id', $showtime->id)
                ->whereIn('seat_id', $sortedIds)
                ->where('status', 'BLOCKED')
                ->update([
                    'status' => 'AVAILABLE',
                    'blocked_reason' => null,
                    'updated_at' => now('UTC'),
                ]);

            $this->auditLogger->log(
                action: 'showtime_seats.unblocked',
                entityType: 'showtimes',
                entityId: $showtime->id,
                newValues: ['seat_ids' => $sortedIds, 'unblocked_count' => $count],
                branchId: $showtime->branch_id,
                actor: $actor,
            );

            return $count;
        });
    }
}

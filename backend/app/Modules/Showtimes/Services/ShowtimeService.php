<?php

namespace App\Modules\Showtimes\Services;

use App\Exceptions\DomainException;
use App\Models\Movie;
use App\Models\Seat;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\Theater;
use App\Models\User;
use App\Services\AuditLogger;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class ShowtimeService
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function create(User $actor, array $data): Showtime
    {
        $movie = Movie::query()->findOrFail($data['movie_id']);
        $theater = Theater::query()->findOrFail($data['theater_id']);

        if (! $actor->canAccessBranch($theater->branch_id)) {
            throw new DomainException('Cannot schedule showtime for another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        if (! $theater->is_active) {
            throw new DomainException('Target theater is inactive.', 'THEATER_INACTIVE', 422);
        }

        $activeSeats = Seat::query()
            ->where('theater_id', $theater->id)
            ->where('is_active', true)
            ->orderBy('id')
            ->get();

        if ($activeSeats->isEmpty()) {
            throw new DomainException('Theater must have an active seat layout before scheduling showtimes.', 'THEATER_HAS_NO_SEATS', 422);
        }

        $startsAtUtc = Carbon::parse($data['starts_at'])->utc();
        $bufferMinutes = (int) config('cineflow.booking.cleaning_buffer_minutes', 15);
        $endsAtUtc = $startsAtUtc->copy()->addMinutes($movie->duration_minutes + $bufferMinutes);

        return DB::transaction(function () use ($actor, $movie, $theater, $startsAtUtc, $endsAtUtc, $data, $activeSeats) {
            $overlap = Showtime::query()
                ->where('theater_id', $theater->id)
                ->where('status', '!=', 'CANCELLED')
                ->where('starts_at', '<', $endsAtUtc)
                ->where('ends_at', '>', $startsAtUtc)
                ->exists();

            if ($overlap) {
                throw new DomainException(
                    'Showtime overlaps with an existing screening in this theater.',
                    'SHOWTIME_OVERLAP',
                    409
                );
            }

            $showtime = Showtime::query()->create([
                'movie_id' => $movie->id,
                'theater_id' => $theater->id,
                'branch_id' => $theater->branch_id,
                'starts_at' => $startsAtUtc,
                'ends_at' => $endsAtUtc,
                'base_price_usd' => $data['base_price_usd'],
                'status' => $data['status'] ?? 'ON_SALE',
            ]);

            $now = now('UTC');
            $rows = $activeSeats->map(fn (Seat $seat) => [
                'showtime_id' => $showtime->id,
                'seat_id' => $seat->id,
                'seat_type' => $seat->seat_type,
                'price_usd' => round(((float) $data['base_price_usd'] * (float) $seat->price_multiplier) + (float) $seat->extra_price_usd, 2),
                'status' => 'AVAILABLE',
                'version' => 0,
                'created_at' => $now,
                'updated_at' => $now,
            ])->all();

            foreach (array_chunk($rows, 200) as $chunk) {
                ShowtimeSeat::query()->insert($chunk);
            }

            $this->auditLogger->log(
                action: 'showtime.created',
                entityType: 'showtimes',
                entityId: $showtime->id,
                newValues: [
                    'movie_id' => $movie->id,
                    'theater_id' => $theater->id,
                    'starts_at_utc' => $startsAtUtc->toIso8601String(),
                    'seat_count' => count($rows),
                ],
                branchId: $theater->branch_id,
                actor: $actor,
            );

            return $showtime->load(['movie', 'theater', 'branch']);
        });
    }

    public function update(User $actor, Showtime $showtime, array $data): Showtime
    {
        if (! $actor->canAccessBranch($showtime->branch_id)) {
            throw new DomainException('Cannot modify showtime from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $oldValues = $showtime->only(['starts_at', 'ends_at', 'base_price_usd', 'status']);

        return DB::transaction(function () use ($actor, $showtime, $data, $oldValues) {
            if (isset($data['starts_at'])) {
                $showtime->loadMissing('movie');
                $startsAtUtc = Carbon::parse($data['starts_at'])->utc();
                $bufferMinutes = (int) config('cineflow.booking.cleaning_buffer_minutes', 15);
                $endsAtUtc = $startsAtUtc->copy()->addMinutes($showtime->movie->duration_minutes + $bufferMinutes);

                $overlap = Showtime::query()
                    ->where('theater_id', $showtime->theater_id)
                    ->where('id', '!=', $showtime->id)
                    ->where('status', '!=', 'CANCELLED')
                    ->where('starts_at', '<', $endsAtUtc)
                    ->where('ends_at', '>', $startsAtUtc)
                    ->exists();

                if ($overlap) {
                    throw new DomainException('Updated time overlaps with another screening.', 'SHOWTIME_OVERLAP', 409);
                }

                $data['starts_at'] = $startsAtUtc;
                $data['ends_at'] = $endsAtUtc;
            }

            $showtime->fill($data)->save();
            $fresh = $showtime->fresh()->load(['movie', 'theater', 'branch']);

            $this->auditLogger->log(
                action: 'showtime.updated',
                entityType: 'showtimes',
                entityId: $fresh->id,
                oldValues: $oldValues,
                newValues: $fresh->only(['starts_at', 'ends_at', 'base_price_usd', 'status']),
                branchId: $fresh->branch_id,
                actor: $actor,
            );

            return $fresh;
        });
    }
}

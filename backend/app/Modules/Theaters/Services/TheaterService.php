<?php

namespace App\Modules\Theaters\Services;

use App\Exceptions\DomainException;
use App\Models\Seat;
use App\Models\Theater;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Support\Facades\DB;

class TheaterService
{
    private const DEFAULT_MULTIPLIERS = [
        'STANDARD' => 1.00,
        'VIP' => 1.35,
        'COUPLE' => 2.00,
    ];

    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function create(User $actor, array $data): Theater
    {
        $branchId = $actor->isSuperAdmin()
            ? ($data['cinema_branch_id'] ?? null)
            : $actor->branch_id;

        if (! $branchId) {
            throw new DomainException('cinema_branch_id is required.', 'VALIDATION_ERROR', 422);
        }

        if (! $actor->canAccessBranch((int) $branchId)) {
            throw new DomainException('Cannot create theater in another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $exists = Theater::query()
            ->where('branch_id', $branchId)
            ->where('name', $data['name'])
            ->exists();

        if ($exists) {
            throw new DomainException('A theater with this name already exists in this branch.', 'THEATER_EXISTS', 409);
        }

        $theater = Theater::query()->create([
            'branch_id' => $branchId,
            'name' => $data['name'],
            'screen_type' => $data['screen_type'],
            'total_rows' => $data['total_rows'],
            'total_cols' => $data['total_cols'],
            'is_active' => $data['is_active'] ?? true,
        ]);

        $this->auditLogger->log(
            action: 'theater.created',
            entityType: 'theaters',
            entityId: $theater->id,
            newValues: $theater->toArray(),
            branchId: $theater->branch_id,
            actor: $actor,
        );

        return $theater;
    }

    public function update(User $actor, Theater $theater, array $data): Theater
    {
        if (! $actor->canAccessBranch($theater->branch_id)) {
            throw new DomainException('Cannot modify theater from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $oldValues = $theater->only(['name', 'screen_type', 'total_rows', 'total_cols', 'is_active']);
        $theater->fill($data)->save();
        $fresh = $theater->fresh();

        $this->auditLogger->log(
            action: 'theater.updated',
            entityType: 'theaters',
            entityId: $fresh->id,
            oldValues: $oldValues,
            newValues: $fresh->only(['name', 'screen_type', 'total_rows', 'total_cols', 'is_active']),
            branchId: $fresh->branch_id,
            actor: $actor,
        );

        return $fresh;
    }

    public function saveSeatLayout(User $actor, Theater $theater, array $seatsInput): Theater
    {
        if (! $actor->canAccessBranch($theater->branch_id)) {
            throw new DomainException('Cannot modify seat layout for another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $seenCoords = [];
        foreach ($seatsInput as $seat) {
            if ($seat['row_index'] >= $theater->total_rows || $seat['col_index'] >= $theater->total_cols) {
                throw new DomainException(
                    "Seat {$seat['seat_code']} coordinates exceed theater grid dimensions ({$theater->total_rows}x{$theater->total_cols}).",
                    'INVALID_SEAT_GRID',
                    422
                );
            }

            $coordKey = "{$seat['row_index']}:{$seat['col_index']}";
            if (isset($seenCoords[$coordKey])) {
                throw new DomainException(
                    "Duplicate seat coordinate ({$coordKey}) in layout payload.",
                    'DUPLICATE_SEAT_COORDINATE',
                    422
                );
            }
            $seenCoords[$coordKey] = true;
        }

        return DB::transaction(function () use ($actor, $theater, $seatsInput) {
            $codesInPayload = [];

            foreach ($seatsInput as $seatData) {
                $codesInPayload[] = $seatData['seat_code'];
                $multiplier = $seatData['price_multiplier'] ?? self::DEFAULT_MULTIPLIERS[$seatData['seat_type']] ?? 1.00;

                Seat::withTrashed()->updateOrCreate(
                    ['theater_id' => $theater->id, 'seat_code' => $seatData['seat_code']],
                    [
                        'row_label' => $seatData['row_label'],
                        'seat_number' => $seatData['seat_number'],
                        'row_index' => $seatData['row_index'],
                        'col_index' => $seatData['col_index'],
                        'seat_type' => $seatData['seat_type'],
                        'price_multiplier' => $multiplier,
                        'extra_price_usd' => $seatData['surcharge_usd'] ?? 0.00,
                        'is_active' => $seatData['is_active'] ?? true,
                        'deleted_at' => null,
                    ]
                );
            }

            Seat::query()
                ->where('theater_id', $theater->id)
                ->whereNotIn('seat_code', $codesInPayload)
                ->update(['is_active' => false]);

            $this->auditLogger->log(
                action: 'theater.seat_layout_saved',
                entityType: 'theaters',
                entityId: $theater->id,
                newValues: ['seat_count' => count($seatsInput)],
                branchId: $theater->branch_id,
                actor: $actor,
            );

            return $theater->load(['seats' => fn ($q) => $q->where('is_active', true)->orderBy('row_index')->orderBy('col_index')]);
        });
    }
}

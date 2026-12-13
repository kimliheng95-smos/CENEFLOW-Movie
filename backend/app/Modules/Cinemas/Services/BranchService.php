<?php

namespace App\Modules\Cinemas\Services;

use App\Exceptions\DomainException;
use App\Models\Cinema;
use App\Models\CinemaBranch;
use App\Models\User;
use App\Services\AuditLogger;

class BranchService
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function create(User $actor, array $data): CinemaBranch
    {
        if (! $actor->isSuperAdmin()) {
            throw new DomainException('Only super admins can create new cinema branches.', 'FORBIDDEN', 403);
        }

        $cinemaId = $data['cinema_id'] ?? Cinema::query()->value('id');
        if (! $cinemaId) {
            throw new DomainException('Base cinema record does not exist.', 'RESOURCE_NOT_FOUND', 404);
        }

        $branch = CinemaBranch::query()->create([
            'cinema_id' => $cinemaId,
            'code' => strtoupper($data['code']),
            'name' => $data['name'],
            'city' => $data['city'],
            'address' => $data['address'],
            'phone' => $data['phone'] ?? null,
            'latitude' => $data['latitude'] ?? null,
            'longitude' => $data['longitude'] ?? null,
            'timezone' => $data['timezone'] ?? config('cineflow.display_timezone', 'Asia/Phnom_Penh'),
            'opening_hours' => $data['opening_hours_json'] ?? $data['opening_hours'] ?? null,
            'is_active' => $data['is_active'] ?? true,
        ]);

        $this->auditLogger->log(
            action: 'branch.created',
            entityType: 'cinema_branches',
            entityId: $branch->id,
            newValues: $branch->toArray(),
            branchId: $branch->id,
            actor: $actor,
        );

        return $branch;
    }

    public function update(User $actor, CinemaBranch $branch, array $data): CinemaBranch
    {
        if (! $actor->canAccessBranch($branch->id)) {
            throw new DomainException('You cannot modify another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $oldValues = $branch->only(['code', 'name', 'city', 'address', 'phone', 'is_active']);
        if (array_key_exists('opening_hours_json', $data)) {
            $data['opening_hours'] = $data['opening_hours_json'];
            unset($data['opening_hours_json']);
        }
        if (isset($data['code'])) {
            $data['code'] = strtoupper($data['code']);
        }

        $branch->fill($data)->save();
        $fresh = $branch->fresh();

        $this->auditLogger->log(
            action: 'branch.updated',
            entityType: 'cinema_branches',
            entityId: $fresh->id,
            oldValues: $oldValues,
            newValues: $fresh->only(['code', 'name', 'city', 'address', 'phone', 'is_active']),
            branchId: $fresh->id,
            actor: $actor,
        );

        return $fresh;
    }
}

<?php

namespace App\Modules\Users\Services;

use App\Exceptions\DomainException;
use App\Models\Role;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class StaffService
{
    private const BRANCH_ADMIN_ASSIGNABLE_ROLES = [
        'booking_manager',
        'cashier',
        'ticket_staff',
    ];

    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function listStaff(User $actor, int $perPage = 20): LengthAwarePaginator
    {
        $query = User::query()
            ->with(['roles', 'branch'])
            ->whereHas('roles', fn ($q) => $q->where('slug', '!=', 'customer'))
            ->orderByDesc('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        }

        return $query->paginate($perPage);
    }

    public function createStaff(User $actor, array $data): User
    {
        $role = Role::query()->where('slug', $data['role_slug'])->firstOrFail();

        $branchId = $this->resolveBranchAndAuthorizeRole($actor, $role, $data['cinema_branch_id'] ?? null);

        return DB::transaction(function () use ($actor, $data, $role, $branchId) {
            $staff = User::query()->create([
                'uuid' => (string) Str::uuid(),
                'branch_id' => $branchId,
                'full_name' => $data['full_name'],
                'email' => strtolower($data['email']),
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'language' => 'en',
                'status' => 'ACTIVE',
                'email_verified_at' => now('UTC'),
            ]);

            $staff->roles()->attach($role->id, [
                'created_at' => now('UTC'),
            ]);

            $this->auditLogger->log(
                action: 'staff.created',
                entityType: 'users',
                entityId: $staff->id,
                newValues: [
                    'email' => $staff->email,
                    'role' => $role->slug,
                    'cinema_branch_id' => $branchId,
                ],
                branchId: $branchId,
                actor: $actor,
            );

            return $staff->load('roles.permissions', 'branch');
        });
    }

    public function updateStaff(User $actor, User $target, array $data): User
    {
        if (! $actor->isSuperAdmin() && (int) $target->branch_id !== (int) $actor->branch_id) {
            throw new DomainException('Cannot modify staff from another cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $oldSnapshot = [
            'full_name' => $target->full_name,
            'status' => $target->status,
            'cinema_branch_id' => $target->branch_id,
            'roles' => $target->roles()->pluck('slug')->all(),
        ];

        $role = isset($data['role_slug'])
            ? Role::query()->where('slug', $data['role_slug'])->firstOrFail()
            : $target->roles()->first();

        $requestedBranchId = array_key_exists('cinema_branch_id', $data)
            ? $data['cinema_branch_id']
            : $target->branch_id;

        if ($role) {
            $resolvedBranchId = $this->resolveBranchAndAuthorizeRole($actor, $role, $requestedBranchId);
        } else {
            $resolvedBranchId = $requestedBranchId;
        }

        return DB::transaction(function () use ($actor, $target, $data, $role, $resolvedBranchId, $oldSnapshot) {
            $target->fill([
                'full_name' => $data['full_name'] ?? $target->full_name,
                'status' => $data['status'] ?? $target->status,
                'branch_id' => $resolvedBranchId,
            ])->save();

            if (isset($data['role_slug']) && $role) {
                $target->roles()->sync([
                    $role->id => ['created_at' => now('UTC')],
                ]);
            }

            if ($target->status === 'SUSPENDED') {
                $target->tokens()->delete();
            }

            $fresh = $target->fresh()->load('roles.permissions', 'branch');

            $this->auditLogger->log(
                action: 'staff.updated',
                entityType: 'users',
                entityId: $fresh->id,
                oldValues: $oldSnapshot,
                newValues: [
                    'full_name' => $fresh->full_name,
                    'status' => $fresh->status,
                    'cinema_branch_id' => $fresh->branch_id,
                    'roles' => $fresh->roles->pluck('slug')->all(),
                ],
                branchId: $fresh->branch_id,
                actor: $actor,
            );

            return $fresh;
        });
    }

    private function resolveBranchAndAuthorizeRole(User $actor, Role $role, ?int $requestedBranchId): ?int
    {
        if (! $actor->isSuperAdmin()) {
            if (! in_array($role->slug, self::BRANCH_ADMIN_ASSIGNABLE_ROLES, true)) {
                throw new DomainException(
                    'Branch admins can only assign booking_manager, cashier, or ticket_staff roles.',
                    'FORBIDDEN',
                    403
                );
            }

            if ($requestedBranchId !== null && (int) $requestedBranchId !== (int) $actor->branch_id) {
                throw new DomainException('Cannot assign staff to another cinema branch.', 'BRANCH_FORBIDDEN', 403);
            }

            return $actor->branch_id;
        }

        if ($role->is_branch_only && $requestedBranchId === null) {
            throw new DomainException(
                "Role '{$role->slug}' requires a cinema_branch_id.",
                'VALIDATION_ERROR',
                422,
                ['cinema_branch_id' => ['Branch assignment is required for this role.']]
            );
        }

        return $requestedBranchId;
    }
}

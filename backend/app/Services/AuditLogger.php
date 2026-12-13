<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\Request;

class AuditLogger
{
    public function log(
        string $action,
        string $entityType,
        ?int $entityId = null,
        ?array $oldValues = null,
        ?array $newValues = null,
        ?int $branchId = null,
        ?User $actor = null,
        ?Request $request = null,
    ): AuditLog {
        $req = $request ?? request();
        $resolvedActor = $actor ?? $req?->user();

        return AuditLog::query()->create([
            'user_id' => $resolvedActor?->id,
            'branch_id' => $branchId ?? $resolvedActor?->branch_id,
            'action' => $action,
            'target_type' => $entityType,
            'target_id' => $entityId,
            'old_values' => $oldValues,
            'new_values' => $newValues,
            'ip_address' => $req?->ip(),
            'user_agent' => $req?->userAgent() ? mb_substr($req->userAgent(), 0, 512) : null,
            'created_at' => now('UTC'),
        ]);
    }
}

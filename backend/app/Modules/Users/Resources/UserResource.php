<?php

namespace App\Modules\Users\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $this->loadMissing('roles.permissions', 'branch');

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'full_name' => $this->full_name,
            'email' => $this->email,
            'phone' => $this->phone,
            'avatar_url' => $this->avatar_url,
            'preferred_language' => $this->language,
            'status' => $this->status,
            'cinema_branch_id' => $this->branch_id,
            'branch' => $this->whenLoaded('branch', function () {
                return $this->branch ? [
                    'id' => $this->branch->id,
                    'code' => $this->branch->code,
                    'name' => $this->branch->name,
                    'timezone' => $this->branch->timezone,
                ] : null;
            }),
            'roles' => $this->roles->pluck('slug')->values()->all(),
            'permissions' => $this->allPermissionSlugs(),
            'last_login_at' => $this->last_login_at?->utc()->toIso8601String(),
            'created_at' => $this->created_at?->utc()->toIso8601String(),
        ];
    }
}

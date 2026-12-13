<?php

namespace App\Modules\Reports\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AuditLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'actor_id' => $this->user_id,
            'cinema_branch_id' => $this->branch_id,
            'action' => $this->action,
            'entity_type' => $this->target_type,
            'entity_id' => $this->target_id,
            'old_values_json' => $this->old_values,
            'new_values_json' => $this->new_values,
            'ip_address' => $this->ip_address,
            'user_agent' => $this->user_agent,
            'created_at' => $this->created_at?->utc()->toIso8601String(),
            'actor' => $this->whenLoaded('actor', fn () => $this->actor ? [
                'id' => $this->actor->id,
                'full_name' => $this->actor->full_name,
                'email' => $this->actor->email,
            ] : null),
        ];
    }
}

<?php

namespace App\Modules\Promotions\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PromotionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'code' => $this->code,
            'name' => $this->name,
            'description' => $this->description,
            'discount_type' => $this->discount_type,
            'discount_value' => $this->discount_value,
            'min_order_usd' => $this->min_order_usd,
            'max_discount_usd' => $this->max_discount_usd,
            'max_total_uses' => $this->usage_limit,
            'max_uses_per_user' => $this->limit_per_user,
            'used_count' => $this->used_count,
            'starts_at' => $this->starts_at?->utc()->toIso8601String(),
            'ends_at' => $this->ends_at?->utc()->toIso8601String(),
            'is_active' => $this->is_active,
            'created_at' => $this->created_at?->utc()->toIso8601String(),
        ];
    }
}

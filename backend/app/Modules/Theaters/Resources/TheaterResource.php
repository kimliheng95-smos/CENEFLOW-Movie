<?php

namespace App\Modules\Theaters\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TheaterResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'cinema_branch_id' => $this->branch_id,
            'name' => $this->name,
            'screen_type' => $this->screen_type,
            'total_rows' => $this->total_rows,
            'total_cols' => $this->total_cols,
            'is_active' => $this->is_active,
            'seats_count' => $this->whenCounted('seats'),
            'seats' => $this->whenLoaded('seats', function () {
                return $this->seats->map(fn ($seat) => [
                    'id' => $seat->id,
                    'row_label' => $seat->row_label,
                    'seat_number' => $seat->seat_number,
                    'seat_code' => $seat->seat_code,
                    'row_index' => $seat->row_index,
                    'col_index' => $seat->col_index,
                    'seat_type' => $seat->seat_type,
                    'price_multiplier' => $seat->price_multiplier,
                    'surcharge_usd' => $seat->extra_price_usd,
                    'is_active' => $seat->is_active,
                ]);
            }),
        ];
    }
}

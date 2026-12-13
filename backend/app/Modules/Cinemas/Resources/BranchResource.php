<?php

namespace App\Modules\Cinemas\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BranchResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'cinema_id' => $this->cinema_id,
            'code' => $this->code,
            'name' => $this->name,
            'city' => $this->city,
            'address' => $this->address,
            'phone' => $this->phone,
            'latitude' => $this->latitude,
            'longitude' => $this->longitude,
            'timezone' => $this->timezone,
            'opening_hours' => $this->opening_hours,
            'is_active' => $this->is_active,
            'theaters' => $this->whenLoaded('theaters', function () {
                return $this->theaters->map(fn ($t) => [
                    'id' => $t->id,
                    'name' => $t->name,
                    'screen_type' => $t->screen_type,
                    'total_rows' => $t->total_rows,
                    'total_cols' => $t->total_cols,
                    'is_active' => $t->is_active,
                ]);
            }),
        ];
    }
}

<?php

namespace App\Modules\Seats\Resources;

use App\Services\CurrencyConverter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ShowtimeSeatResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $viewer = $request->user('sanctum');
        $effectiveStatus = $this->status;

        if ($effectiveStatus === 'HELD' && $this->held_until !== null && $this->held_until->lte(now('UTC'))) {
            $effectiveStatus = 'AVAILABLE';
        }

        $converter = app(CurrencyConverter::class);

        return [
            'id' => $this->id,
            'seat_id' => $this->seat_id,
            'seat_code' => $this->seat->seat_code,
            'row_label' => $this->seat->row_label,
            'seat_number' => $this->seat->seat_number,
            'row_index' => $this->seat->row_index,
            'col_index' => $this->seat->col_index,
            'seat_type' => $this->seat_type,
            'price_usd' => number_format((float) $this->price_usd, 2, '.', ''),
            'price_khr' => $converter->usdToKhr((float) $this->price_usd),
            'status' => $effectiveStatus,
            'held_by_me' => $viewer && $effectiveStatus === 'HELD' && (int) $this->held_by === (int) $viewer->id,
        ];
    }
}

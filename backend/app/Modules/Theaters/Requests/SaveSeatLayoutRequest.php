<?php

namespace App\Modules\Theaters\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SaveSeatLayoutRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'seats' => ['required', 'array', 'min:1'],
            'seats.*.row_label' => ['required', 'string', 'max:8'],
            'seats.*.seat_number' => ['required', 'integer', 'min:1', 'max:99'],
            'seats.*.seat_code' => ['required', 'string', 'max:16', 'distinct'],
            'seats.*.row_index' => ['required', 'integer', 'min:0'],
            'seats.*.col_index' => ['required', 'integer', 'min:0'],
            'seats.*.seat_type' => ['required', 'in:STANDARD,VIP,COUPLE'],
            'seats.*.price_multiplier' => ['nullable', 'numeric', 'min:0.5', 'max:10'],
            'seats.*.surcharge_usd' => ['nullable', 'numeric', 'min:0', 'max:100'],
            'seats.*.is_active' => ['sometimes', 'boolean'],
        ];
    }
}

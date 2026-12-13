<?php

namespace App\Modules\Showtimes\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateShowtimeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'starts_at' => ['sometimes', 'date', 'after:now'],
            'base_price_usd' => ['sometimes', 'numeric', 'min:1', 'max:500'],
            'status' => ['sometimes', 'in:SCHEDULED,ON_SALE,CANCELLED,COMPLETED'],
        ];
    }
}

<?php

namespace App\Modules\Showtimes\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreShowtimeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'movie_id' => ['required', 'integer', 'exists:movies,id'],
            'theater_id' => ['required', 'integer', 'exists:theaters,id'],
            'starts_at' => ['required', 'date', 'after:now'],
            'base_price_usd' => ['required', 'numeric', 'min:1', 'max:500'],
            'status' => ['sometimes', 'in:SCHEDULED,ON_SALE'],
        ];
    }
}

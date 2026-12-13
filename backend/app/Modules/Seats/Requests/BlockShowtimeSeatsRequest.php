<?php

namespace App\Modules\Seats\Requests;

use Illuminate\Foundation\Http\FormRequest;

class BlockShowtimeSeatsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'seat_ids' => ['required', 'array', 'min:1', 'max:100'],
            'seat_ids.*' => ['integer', 'distinct'],
            'reason' => ['nullable', 'string', 'max:255'],
        ];
    }
}

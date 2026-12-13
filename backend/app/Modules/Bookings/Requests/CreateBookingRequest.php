<?php

namespace App\Modules\Bookings\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CreateBookingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'hold_uuid' => ['required', 'uuid'],
            'currency' => ['required', 'in:USD,KHR'],
            'promo_code' => ['nullable', 'string', 'max:40'],
        ];
    }
}

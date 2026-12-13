<?php

namespace App\Modules\Theaters\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateTheaterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'string', 'max:100'],
            'screen_type' => ['sometimes', 'in:2D,3D,IMAX,VIP_HALL'],
            'total_rows' => ['sometimes', 'integer', 'min:1', 'max:30'],
            'total_cols' => ['sometimes', 'integer', 'min:1', 'max:40'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}

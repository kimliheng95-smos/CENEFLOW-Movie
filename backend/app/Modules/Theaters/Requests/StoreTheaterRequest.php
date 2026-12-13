<?php

namespace App\Modules\Theaters\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreTheaterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'cinema_branch_id' => ['nullable', 'integer', 'exists:cinema_branches,id'],
            'name' => ['required', 'string', 'max:100'],
            'screen_type' => ['required', 'in:2D,3D,IMAX,VIP_HALL'],
            'total_rows' => ['required', 'integer', 'min:1', 'max:30'],
            'total_cols' => ['required', 'integer', 'min:1', 'max:40'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}

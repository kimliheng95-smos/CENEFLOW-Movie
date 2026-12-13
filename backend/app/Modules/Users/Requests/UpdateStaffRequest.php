<?php

namespace App\Modules\Users\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateStaffRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'full_name' => ['sometimes', 'string', 'min:2', 'max:150'],
            'status' => ['sometimes', 'in:ACTIVE,SUSPENDED'],
            'role_slug' => ['sometimes', 'string', 'exists:roles,slug'],
            'cinema_branch_id' => ['sometimes', 'nullable', 'integer', 'exists:cinema_branches,id'],
        ];
    }
}

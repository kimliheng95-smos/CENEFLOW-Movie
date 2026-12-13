<?php

namespace App\Modules\Movies\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreGenreRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'slug' => ['nullable', 'string', 'max:100', 'unique:genres,slug'],
            'name' => ['required', 'string', 'max:100'],
            'name_km' => ['nullable', 'string', 'max:100'],
        ];
    }
}

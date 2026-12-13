<?php

namespace App\Modules\Movies\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreMovieRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'slug' => ['nullable', 'string', 'max:191', 'unique:movies,slug'],
            'title' => ['required', 'string', 'max:200'],
            'title_km' => ['nullable', 'string', 'max:200'],
            'synopsis' => ['nullable', 'string'],
            'duration_minutes' => ['required', 'integer', 'min:1', 'max:600'],
            'age_rating' => ['required', 'in:G,PG,PG-13,R,NC-17'],
            'language' => ['nullable', 'string', 'max:64'],
            'subtitle_language' => ['nullable', 'string', 'max:64'],
            'release_date' => ['nullable', 'date'],
            'poster_url' => ['nullable', 'url', 'max:500'],
            'backdrop_url' => ['nullable', 'url', 'max:500'],
            'trailer_url' => ['nullable', 'url', 'max:500'],
            'status' => ['required', 'in:COMING_SOON,NOW_SHOWING,ENDED'],
            'genre_ids' => ['nullable', 'array'],
            'genre_ids.*' => ['integer', 'exists:genres,id'],
        ];
    }
}

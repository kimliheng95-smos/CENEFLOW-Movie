<?php

namespace App\Modules\Movies\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateMovieRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $movie = $this->route('movie');
        $movieId = is_object($movie) ? $movie->id : $movie;

        return [
            'slug' => ['sometimes', 'string', 'max:191', Rule::unique('movies', 'slug')->ignore($movieId)],
            'title' => ['sometimes', 'string', 'max:200'],
            'title_km' => ['sometimes', 'nullable', 'string', 'max:200'],
            'synopsis' => ['sometimes', 'nullable', 'string'],
            'duration_minutes' => ['sometimes', 'integer', 'min:1', 'max:600'],
            'age_rating' => ['sometimes', 'in:G,PG,PG-13,R,NC-17'],
            'language' => ['sometimes', 'string', 'max:64'],
            'subtitle_language' => ['sometimes', 'nullable', 'string', 'max:64'],
            'release_date' => ['sometimes', 'nullable', 'date'],
            'poster_url' => ['sometimes', 'nullable', 'url', 'max:500'],
            'backdrop_url' => ['sometimes', 'nullable', 'url', 'max:500'],
            'trailer_url' => ['sometimes', 'nullable', 'url', 'max:500'],
            'status' => ['sometimes', 'in:COMING_SOON,NOW_SHOWING,ENDED'],
            'genre_ids' => ['sometimes', 'array'],
            'genre_ids.*' => ['integer', 'exists:genres,id'],
        ];
    }
}

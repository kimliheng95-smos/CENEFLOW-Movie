<?php

namespace App\Modules\Movies\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MovieResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $this->loadMissing('genres');

        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'title' => $this->title,
            'title_km' => $this->title_km,
            'synopsis' => $this->description,
            'duration_minutes' => $this->duration_minutes,
            'age_rating' => $this->age_rating,
            'language' => $this->language,
            'subtitle_language' => $this->subtitle,
            'release_date' => $this->release_date?->format('Y-m-d'),
            'poster_url' => $this->poster_url,
            'backdrop_url' => $this->backdrop_url,
            'trailer_url' => $this->trailer_url,
            'status' => $this->status,
            'genres' => GenreResource::collection($this->genres),
            'created_at' => $this->created_at?->utc()->toIso8601String(),
        ];
    }
}

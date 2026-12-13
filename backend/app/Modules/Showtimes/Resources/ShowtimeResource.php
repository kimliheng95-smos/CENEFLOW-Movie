<?php

namespace App\Modules\Showtimes\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ShowtimeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'movie_id' => $this->movie_id,
            'theater_id' => $this->theater_id,
            'cinema_branch_id' => $this->branch_id,
            'starts_at_utc' => $this->starts_at?->utc()->toIso8601String(),
            'ends_at_utc' => $this->ends_at?->utc()->toIso8601String(),
            'starts_at_local' => $this->starts_at?->copy()->timezone(config('cineflow.display_timezone', 'Asia/Phnom_Penh'))->toIso8601String(),
            'base_price_usd' => number_format((float) $this->base_price_usd, 2, '.', ''),
            'status' => $this->status,
            'available_seats_count' => $this->when(isset($this->available_seats_count), $this->available_seats_count),
            'movie' => $this->whenLoaded('movie', fn () => [
                'id' => $this->movie->id,
                'slug' => $this->movie->slug,
                'title' => $this->movie->title,
                'title_km' => $this->movie->title_km,
                'duration_minutes' => $this->movie->duration_minutes,
                'age_rating' => $this->movie->age_rating,
                'poster_url' => $this->movie->poster_url,
            ]),
            'theater' => $this->whenLoaded('theater', fn () => [
                'id' => $this->theater->id,
                'name' => $this->theater->name,
                'screen_type' => $this->theater->screen_type,
            ]),
            'branch' => $this->whenLoaded('branch', fn () => [
                'id' => $this->branch->id,
                'code' => $this->branch->code,
                'name' => $this->branch->name,
                'timezone' => $this->branch->timezone,
            ]),
        ];
    }
}

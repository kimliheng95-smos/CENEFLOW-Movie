<?php

namespace App\Modules\Movies\Services;

use App\Models\Movie;
use App\Models\User;
use App\Services\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class MovieService
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function create(User $actor, array $data): Movie
    {
        return DB::transaction(function () use ($actor, $data) {
            $slug = $data['slug'] ?? $this->uniqueSlug($data['title']);
            $genreIds = $data['genre_ids'] ?? [];
            unset($data['genre_ids']);

            $data = $this->normalizeColumns($data);

            $movie = Movie::query()->create(array_merge($data, [
                'slug' => $slug,
            ]));

            if ($genreIds !== []) {
                $movie->genres()->sync($genreIds);
            }

            $this->auditLogger->log(
                action: 'movie.created',
                entityType: 'movies',
                entityId: $movie->id,
                newValues: ['slug' => $movie->slug, 'title' => $movie->title, 'status' => $movie->status],
                actor: $actor,
            );

            return $movie->load('genres');
        });
    }

    public function update(User $actor, Movie $movie, array $data): Movie
    {
        return DB::transaction(function () use ($actor, $movie, $data) {
            $oldValues = $movie->only(['title', 'status', 'duration_minutes', 'age_rating']);
            $genreIds = $data['genre_ids'] ?? null;
            unset($data['genre_ids']);

            $movie->fill($this->normalizeColumns($data))->save();
            if ($genreIds !== null) {
                $movie->genres()->sync($genreIds);
            }

            $fresh = $movie->fresh()->load('genres');

            $this->auditLogger->log(
                action: 'movie.updated',
                entityType: 'movies',
                entityId: $fresh->id,
                oldValues: $oldValues,
                newValues: $fresh->only(['title', 'status', 'duration_minutes', 'age_rating']),
                actor: $actor,
            );

            return $fresh;
        });
    }

    public function delete(User $actor, Movie $movie): void
    {
        $movie->delete();

        $this->auditLogger->log(
            action: 'movie.deleted',
            entityType: 'movies',
            entityId: $movie->id,
            oldValues: ['slug' => $movie->slug, 'title' => $movie->title],
            actor: $actor,
        );
    }

    private function uniqueSlug(string $title): string
    {
        $base = Str::slug($title) ?: 'movie';
        $slug = $base;
        $counter = 2;

        while (Movie::withTrashed()->where('slug', $slug)->exists()) {
            $slug = "{$base}-{$counter}";
            $counter++;
        }

        return $slug;
    }

    private function normalizeColumns(array $data): array
    {
        if (array_key_exists('synopsis', $data)) {
            $data['description'] = $data['synopsis'];
            unset($data['synopsis']);
        }

        if (array_key_exists('subtitle_language', $data)) {
            $data['subtitle'] = $data['subtitle_language'];
            unset($data['subtitle_language']);
        }

        return $data;
    }
}

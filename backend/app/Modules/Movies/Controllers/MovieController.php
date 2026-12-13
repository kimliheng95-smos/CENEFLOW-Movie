<?php

namespace App\Modules\Movies\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Movie;
use App\Modules\Movies\Requests\StoreMovieRequest;
use App\Modules\Movies\Requests\UpdateMovieRequest;
use App\Modules\Movies\Resources\MovieResource;
use App\Modules\Movies\Services\MovieService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MovieController extends Controller
{
    public function __construct(private readonly MovieService $movieService) {}

    public function index(Request $request): JsonResponse
    {
        $query = Movie::query()->with('genres')->orderByDesc('release_date')->orderByDesc('id');

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        if ($request->filled('genre')) {
            $genreSlug = $request->query('genre');
            $query->whereHas('genres', fn ($q) => $q->where('slug', $genreSlug));
        }

        if ($request->filled('branch_id')) {
            $branchId = (int) $request->query('branch_id');
            $query->whereHas('showtimes', function ($q) use ($branchId) {
                $q->where('branch_id', $branchId)
                    ->where('status', 'ON_SALE')
                    ->where('starts_at', '>', now('UTC'));
            });
        }

        if ($request->filled('search')) {
            $term = trim((string) $request->query('search'));
            $query->where(function ($q) use ($term) {
                $q->where('title', 'like', "%{$term}%")
                    ->orWhere('title_km', 'like', "%{$term}%");
            });
        }

        $paginator = $query->paginate((int) $request->query('per_page', 15));

        return ApiResponse::paginated($paginator, MovieResource::collection($paginator));
    }

    public function show(string $slug): JsonResponse
    {
        $movie = Movie::query()->with('genres')->where('slug', $slug)->firstOrFail();

        return ApiResponse::success(new MovieResource($movie));
    }

    public function store(StoreMovieRequest $request): JsonResponse
    {
        $movie = $this->movieService->create($request->user(), $request->validated());

        return ApiResponse::created(new MovieResource($movie), 'Movie created.');
    }

    public function update(UpdateMovieRequest $request, Movie $movie): JsonResponse
    {
        $updated = $this->movieService->update($request->user(), $movie, $request->validated());

        return ApiResponse::success(new MovieResource($updated), 'Movie updated.');
    }

    public function destroy(Request $request, Movie $movie): JsonResponse
    {
        $this->movieService->delete($request->user(), $movie);

        return ApiResponse::success(null, 'Movie archived.');
    }
}

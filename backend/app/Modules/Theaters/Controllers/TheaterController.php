<?php

namespace App\Modules\Theaters\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Theater;
use App\Modules\Theaters\Requests\SaveSeatLayoutRequest;
use App\Modules\Theaters\Requests\StoreTheaterRequest;
use App\Modules\Theaters\Requests\UpdateTheaterRequest;
use App\Modules\Theaters\Resources\TheaterResource;
use App\Modules\Theaters\Services\TheaterService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TheaterController extends Controller
{
    public function __construct(private readonly TheaterService $theaterService) {}

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = Theater::query()->withCount('seats')->orderBy('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        } elseif ($request->filled('cinema_branch_id')) {
            $query->where('branch_id', (int) $request->query('cinema_branch_id'));
        }

        return ApiResponse::success(TheaterResource::collection($query->get()));
    }

    public function show(Request $request, Theater $theater): JsonResponse
    {
        if (! $request->user()->canAccessBranch($theater->branch_id)) {
            return ApiResponse::error('Cannot access theater from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $theater->load(['seats' => fn ($q) => $q->where('is_active', true)->orderBy('row_index')->orderBy('col_index')]);

        return ApiResponse::success(new TheaterResource($theater));
    }

    public function store(StoreTheaterRequest $request): JsonResponse
    {
        $theater = $this->theaterService->create($request->user(), $request->validated());

        return ApiResponse::created(new TheaterResource($theater), 'Theater created.');
    }

    public function update(UpdateTheaterRequest $request, Theater $theater): JsonResponse
    {
        $updated = $this->theaterService->update($request->user(), $theater, $request->validated());

        return ApiResponse::success(new TheaterResource($updated), 'Theater updated.');
    }

    public function saveLayout(SaveSeatLayoutRequest $request, Theater $theater): JsonResponse
    {
        $updated = $this->theaterService->saveSeatLayout($request->user(), $theater, $request->validated()['seats']);

        return ApiResponse::success(new TheaterResource($updated), 'Theater seat layout saved.');
    }
}

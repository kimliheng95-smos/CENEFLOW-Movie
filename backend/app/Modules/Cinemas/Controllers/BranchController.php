<?php

namespace App\Modules\Cinemas\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\CinemaBranch;
use App\Modules\Cinemas\Requests\StoreBranchRequest;
use App\Modules\Cinemas\Requests\UpdateBranchRequest;
use App\Modules\Cinemas\Resources\BranchResource;
use App\Modules\Cinemas\Services\BranchService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BranchController extends Controller
{
    public function __construct(private readonly BranchService $branchService) {}

    public function index(Request $request): JsonResponse
    {
        $query = CinemaBranch::query()->where('is_active', true)->orderBy('id');

        if ($request->filled('city')) {
            $query->where('city', $request->query('city'));
        }

        if ($request->filled('movie_id')) {
            $movieId = (int) $request->query('movie_id');
            $query->whereHas('showtimes', function ($q) use ($movieId) {
                $q->where('movie_id', $movieId)
                    ->where('status', 'ON_SALE')
                    ->where('starts_at', '>', now('UTC'));
            });
        }

        return ApiResponse::success(BranchResource::collection($query->get()));
    }

    public function show(CinemaBranch $branch): JsonResponse
    {
        $branch->load(['theaters' => fn ($q) => $q->where('is_active', true)]);

        return ApiResponse::success(new BranchResource($branch));
    }

    public function store(StoreBranchRequest $request): JsonResponse
    {
        $branch = $this->branchService->create($request->user(), $request->validated());

        return ApiResponse::created(new BranchResource($branch), 'Cinema branch created.');
    }

    public function update(UpdateBranchRequest $request, CinemaBranch $branch): JsonResponse
    {
        $updated = $this->branchService->update($request->user(), $branch, $request->validated());

        return ApiResponse::success(new BranchResource($updated), 'Cinema branch updated.');
    }
}

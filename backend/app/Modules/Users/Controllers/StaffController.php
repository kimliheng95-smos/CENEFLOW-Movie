<?php

namespace App\Modules\Users\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Modules\Users\Requests\StoreStaffRequest;
use App\Modules\Users\Requests\UpdateStaffRequest;
use App\Modules\Users\Resources\UserResource;
use App\Modules\Users\Services\StaffService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class StaffController extends Controller
{
    public function __construct(private readonly StaffService $staffService) {}

    public function index(Request $request): JsonResponse
    {
        $paginator = $this->staffService->listStaff($request->user(), (int) $request->query('per_page', 20));

        return ApiResponse::paginated($paginator, UserResource::collection($paginator));
    }

    public function store(StoreStaffRequest $request): JsonResponse
    {
        $staff = $this->staffService->createStaff($request->user(), $request->validated());

        return ApiResponse::created(new UserResource($staff), 'Staff account created.');
    }

    public function update(UpdateStaffRequest $request, User $user): JsonResponse
    {
        $staff = $this->staffService->updateStaff($request->user(), $user, $request->validated());

        return ApiResponse::success(new UserResource($staff), 'Staff account updated.');
    }
}

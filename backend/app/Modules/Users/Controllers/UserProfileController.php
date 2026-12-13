<?php

namespace App\Modules\Users\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Modules\Users\Requests\RegisterDeviceRequest;
use App\Modules\Users\Requests\UpdatePasswordRequest;
use App\Modules\Users\Requests\UpdateProfileRequest;
use App\Modules\Users\Resources\UserResource;
use App\Modules\Users\Services\UserService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class UserProfileController extends Controller
{
    public function __construct(private readonly UserService $userService) {}

    public function show(Request $request): JsonResponse
    {
        return ApiResponse::success(new UserResource($request->user()->load('roles.permissions', 'branch')));
    }

    public function update(UpdateProfileRequest $request): JsonResponse
    {
        $user = $this->userService->updateProfile($request->user(), $request->validated());

        return ApiResponse::success(new UserResource($user), 'Profile updated successfully.');
    }

    public function updatePassword(UpdatePasswordRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $this->userService->updatePassword($request->user(), $validated['current_password'], $validated['password']);

        return ApiResponse::success(null, 'Password updated successfully.');
    }

    public function registerDevice(RegisterDeviceRequest $request): JsonResponse
    {
        $device = $this->userService->registerDevice($request->user(), $request->validated());

        return ApiResponse::created([
            'id' => $device->id,
            'platform' => $device->platform,
            'device_name' => $device->device_name,
        ], 'Device registered for push notifications.');
    }

    public function unregisterDevice(Request $request): JsonResponse
    {
        $data = $request->validate([
            'fcm_token' => ['required', 'string', 'max:512'],
        ]);

        $this->userService->unregisterDevice($request->user(), $data['fcm_token']);

        return ApiResponse::success(null, 'Device unregistered.');
    }
}

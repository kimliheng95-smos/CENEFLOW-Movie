<?php

use App\Modules\Users\Controllers\NotificationController;
use App\Modules\Users\Controllers\StaffController;
use App\Modules\Users\Controllers\UserProfileController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function () {
    Route::prefix('users')->group(function () {
        Route::get('/profile', [UserProfileController::class, 'show']);
        Route::patch('/profile', [UserProfileController::class, 'update']);
        Route::patch('/password', [UserProfileController::class, 'updatePassword']);
        Route::post('/devices', [UserProfileController::class, 'registerDevice']);
        Route::delete('/devices', [UserProfileController::class, 'unregisterDevice']);
    });

    Route::prefix('notifications')->group(function () {
        Route::get('/', [NotificationController::class, 'index']);
        Route::patch('/{notification}/read', [NotificationController::class, 'markRead']);
    });

    Route::prefix('admin/staff')
        ->middleware(['permission:staff.manage', 'branch.scope'])
        ->group(function () {
            Route::get('/', [StaffController::class, 'index']);
            Route::post('/', [StaffController::class, 'store']);
            Route::patch('/{user}', [StaffController::class, 'update']);
        });
});

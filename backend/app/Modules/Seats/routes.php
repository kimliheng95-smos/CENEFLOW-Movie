<?php

use App\Modules\Seats\Controllers\SeatAvailabilityController;
use Illuminate\Support\Facades\Route;

Route::get('/showtimes/{showtime}/seats', [SeatAvailabilityController::class, 'show']);

Route::prefix('admin/showtimes/{showtime}/seats')
    ->middleware(['auth:sanctum', 'permission:seats.block', 'branch.scope'])
    ->group(function () {
        Route::post('/block', [SeatAvailabilityController::class, 'block']);
        Route::post('/unblock', [SeatAvailabilityController::class, 'unblock']);
    });

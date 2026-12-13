<?php

use App\Modules\Showtimes\Controllers\ShowtimeController;
use Illuminate\Support\Facades\Route;

Route::get('/showtimes', [ShowtimeController::class, 'index']);
Route::get('/showtimes/{showtime}', [ShowtimeController::class, 'show']);

Route::prefix('admin/showtimes')
    ->middleware(['auth:sanctum', 'permission:showtimes.manage', 'branch.scope'])
    ->group(function () {
        Route::post('/', [ShowtimeController::class, 'store']);
        Route::patch('/{showtime}', [ShowtimeController::class, 'update']);
    });

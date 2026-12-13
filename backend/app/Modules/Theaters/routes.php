<?php

use App\Modules\Theaters\Controllers\TheaterController;
use Illuminate\Support\Facades\Route;

Route::prefix('admin/theaters')
    ->middleware(['auth:sanctum', 'permission:theaters.manage', 'branch.scope'])
    ->group(function () {
        Route::get('/', [TheaterController::class, 'index']);
        Route::get('/{theater}', [TheaterController::class, 'show']);
        Route::post('/', [TheaterController::class, 'store']);
        Route::patch('/{theater}', [TheaterController::class, 'update']);
        Route::put('/{theater}/seats/layout', [TheaterController::class, 'saveLayout']);
    });

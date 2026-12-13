<?php

use App\Modules\Promotions\Controllers\PromotionController;
use Illuminate\Support\Facades\Route;

Route::get('/promotions', [PromotionController::class, 'publicActive']);

Route::prefix('admin/promotions')
    ->middleware(['auth:sanctum', 'permission:promotions.manage', 'branch.scope'])
    ->group(function () {
        Route::get('/', [PromotionController::class, 'index']);
        Route::post('/', [PromotionController::class, 'store']);
        Route::patch('/{promotion}', [PromotionController::class, 'update']);
    });

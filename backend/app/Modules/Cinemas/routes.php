<?php

use App\Modules\Cinemas\Controllers\BranchController;
use App\Modules\Cinemas\Controllers\CinemaController;
use Illuminate\Support\Facades\Route;

Route::get('/cinemas', [CinemaController::class, 'index']);
Route::get('/branches', [BranchController::class, 'index']);
Route::get('/branches/{branch}', [BranchController::class, 'show']);

Route::prefix('admin/branches')
    ->middleware(['auth:sanctum', 'permission:branches.manage', 'branch.scope'])
    ->group(function () {
        Route::post('/', [BranchController::class, 'store']);
        Route::patch('/{branch}', [BranchController::class, 'update']);
    });

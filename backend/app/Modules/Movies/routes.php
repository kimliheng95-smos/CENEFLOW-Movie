<?php

use App\Modules\Movies\Controllers\GenreController;
use App\Modules\Movies\Controllers\MovieController;
use Illuminate\Support\Facades\Route;

Route::get('/genres', [GenreController::class, 'index']);
Route::get('/movies', [MovieController::class, 'index']);
Route::get('/movies/{slug}', [MovieController::class, 'show']);

Route::prefix('admin')->middleware(['auth:sanctum', 'permission:movies.manage'])->group(function () {
    Route::post('/genres', [GenreController::class, 'store']);
    Route::post('/movies', [MovieController::class, 'store']);
    Route::patch('/movies/{movie}', [MovieController::class, 'update']);
    Route::delete('/movies/{movie}', [MovieController::class, 'destroy']);
});

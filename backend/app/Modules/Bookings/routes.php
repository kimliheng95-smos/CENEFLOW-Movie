<?php

use App\Modules\Bookings\Controllers\BookingController;
use App\Modules\Bookings\Controllers\SeatHoldController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'permission:bookings.create'])->prefix('bookings')->group(function () {
    Route::post('/holds', [SeatHoldController::class, 'store'])->middleware('throttle:holds');
    Route::delete('/holds/{holdUuid}', [SeatHoldController::class, 'destroy']);
    Route::post('/validate-promo', [BookingController::class, 'validatePromo']);
    Route::post('/', [BookingController::class, 'store']);
});

Route::middleware(['auth:sanctum', 'permission:bookings.view_own'])->prefix('bookings')->group(function () {
    Route::get('/', [BookingController::class, 'index']);
    Route::get('/{bookingCode}', [BookingController::class, 'show']);
    Route::post('/{bookingCode}/cancel', [BookingController::class, 'cancel']);
});

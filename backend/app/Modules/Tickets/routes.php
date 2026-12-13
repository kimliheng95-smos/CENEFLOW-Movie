<?php

use App\Modules\Tickets\Controllers\StaffTicketController;
use App\Modules\Tickets\Controllers\TicketController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function () {
    Route::prefix('tickets')->middleware('permission:tickets.view_own')->group(function () {
        Route::get('/', [TicketController::class, 'index']);
        Route::get('/{ticketCode}', [TicketController::class, 'show']);
    });

    Route::prefix('staff/tickets')
        ->middleware(['permission:tickets.validate', 'branch.scope'])
        ->group(function () {
            Route::post('/validate', [StaffTicketController::class, 'validateQr']);
            Route::get('/scans', [StaffTicketController::class, 'scans']);
        });
});

<?php

use App\Modules\Reports\Controllers\AdminDashboardController;
use App\Modules\Reports\Controllers\SystemAdminController;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->middleware('auth:sanctum')->group(function () {
    Route::get('/dashboard', [AdminDashboardController::class, 'dashboard'])
        ->middleware(['permission:reports.view', 'branch.scope']);

    Route::get('/bookings', [AdminDashboardController::class, 'bookings'])
        ->middleware(['permission:bookings.manage', 'branch.scope']);
    Route::post('/bookings/{bookingCode}/release-hold', [AdminDashboardController::class, 'releaseHold'])
        ->middleware(['permission:bookings.manage', 'branch.scope']);

    Route::get('/reports/sales', [AdminDashboardController::class, 'salesReport'])
        ->middleware(['permission:reports.view', 'branch.scope']);
    Route::get('/reports/occupancy', [AdminDashboardController::class, 'occupancyReport'])
        ->middleware(['permission:reports.view', 'branch.scope']);

    Route::get('/audit-logs', [SystemAdminController::class, 'auditLogs'])
        ->middleware(['permission:audit_logs.view', 'branch.scope']);

    Route::get('/settings', [SystemAdminController::class, 'settings'])
        ->middleware('permission:settings.manage');
    Route::patch('/settings', [SystemAdminController::class, 'updateSettings'])
        ->middleware('permission:settings.manage');
});

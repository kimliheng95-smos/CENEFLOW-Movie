<?php

use App\Modules\Payments\Controllers\AdminPaymentController;
use App\Modules\Payments\Controllers\PaymentController;
use App\Modules\Payments\Controllers\WebhookController;
use Illuminate\Support\Facades\Route;

Route::post('/webhooks/payments/{provider}', [WebhookController::class, 'handle']);

Route::middleware('auth:sanctum')->group(function () {
    Route::prefix('payments')->group(function () {
        Route::get('/{paymentUuid}/status', [PaymentController::class, 'status']);
        if (! app()->isProduction() && config('cineflow.payment.mode') === 'sandbox') {
            Route::post('/{paymentUuid}/sandbox-simulate', [PaymentController::class, 'sandboxSimulate']);
        }
    });

    Route::prefix('admin/payments')
        ->middleware(['branch.scope'])
        ->group(function () {
            Route::get('/', [AdminPaymentController::class, 'index'])
                ->middleware('permission:payments.view');
            Route::post('/{paymentUuid}/reconcile', [AdminPaymentController::class, 'reconcile'])
                ->middleware('permission:payments.reconcile');
            Route::post('/{paymentUuid}/refund', [AdminPaymentController::class, 'refund'])
                ->middleware('permission:payments.refund');
        });
});

<?php

use App\Http\Responses\ApiResponse;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:api')->group(function () {
    Route::get('/health', fn () => ApiResponse::success([
        'service' => 'cineflow-api',
        'version' => 'v1',
        'payment_mode' => config('cineflow.payment.mode'),
    ], 'CINEFLOW API v1 is healthy.'));

    require app_path('Modules/Authentication/routes.php');
    require app_path('Modules/Users/routes.php');
    require app_path('Modules/Cinemas/routes.php');
    require app_path('Modules/Movies/routes.php');
    require app_path('Modules/Theaters/routes.php');
    require app_path('Modules/Showtimes/routes.php');
    require app_path('Modules/Seats/routes.php');
    require app_path('Modules/Promotions/routes.php');
    require app_path('Modules/Reports/routes.php');

    foreach (['Bookings', 'Payments', 'Tickets'] as $stage3Module) {
        $moduleRoutes = app_path("Modules/{$stage3Module}/routes.php");
        if (file_exists($moduleRoutes)) {
            require $moduleRoutes;
        }
    }
});

<?php

return [
    'api_prefix' => 'v1',

    'display_timezone' => env('CINEFLOW_DISPLAY_TIMEZONE', 'Asia/Phnom_Penh'),

    'booking' => [
        'hold_ttl_seconds' => (int) env('CINEFLOW_HOLD_TTL_SECONDS', 300),
        'max_seats_per_booking' => (int) env('CINEFLOW_MAX_SEATS_PER_BOOKING', 8),
        'cutoff_minutes' => (int) env('CINEFLOW_BOOKING_CUTOFF_MINUTES', 0),
        'cleaning_buffer_minutes' => (int) env('CINEFLOW_CLEANING_BUFFER_MINUTES', 15),
    ],

    'currency' => [
        'usd_to_khr_rate' => (float) env('CINEFLOW_USD_TO_KHR_RATE', 4100),
        'khr_rounding_unit' => (int) env('CINEFLOW_KHR_ROUNDING_UNIT', 100),
    ],

    'payment' => [
        'mode' => env('CINEFLOW_PAYMENT_MODE', 'sandbox'),
        'bakong_merchant_id' => env('BAKONG_MERCHANT_ID', 'abaakhppxxx@abaa'),
        'bakong_merchant_name' => env('BAKONG_MERCHANT_NAME', 'LIHENG KIM'),
        'bakong_merchant_city' => env('BAKONG_MERCHANT_CITY', 'Phnom Penh'),
        'aba_account_usd' => env('ABA_ACCOUNT_USD', '012319648'),
        'aba_account_khr' => env('ABA_ACCOUNT_KHR', '012319646'),
        'aba_bank_name' => env('ABA_BANK_NAME', 'ABA Bank'),
        'aba_p2p_id' => env('ABA_P2P_ID', '3431AECC5DA8'),
        'bakong_webhook_secret' => env('BAKONG_WEBHOOK_SECRET', ''),
    ],

    'ticket' => [
        'checkin_open_minutes_before' => (int) env('CINEFLOW_CHECKIN_OPEN_MINUTES_BEFORE', 60),
    ],

    'auth' => [
        'customer_token_ttl_days' => (int) env('CINEFLOW_CUSTOMER_TOKEN_TTL_DAYS', 30),
        'staff_token_ttl_hours' => (int) env('CINEFLOW_STAFF_TOKEN_TTL_HOURS', 12),
    ],
];

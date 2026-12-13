<?php

namespace App\Http\Responses;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;

class ApiResponse
{
    public static function success(
        mixed $data = null,
        string $message = 'OK',
        int $status = 200,
        array $meta = [],
    ): JsonResponse {
        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'meta' => array_merge([
                'timestamp_utc' => now('UTC')->toIso8601String(),
                'display_timezone' => config('cineflow.display_timezone', 'Asia/Phnom_Penh'),
            ], $meta),
            'request_id' => request()->attributes->get('request_id'),
        ], $status);
    }

    public static function created(
        mixed $data = null,
        string $message = 'Created successfully.',
        array $meta = [],
    ): JsonResponse {
        return self::success($data, $message, 201, $meta);
    }

    public static function paginated(
        LengthAwarePaginator $paginator,
        mixed $items = null,
        string $message = 'OK',
    ): JsonResponse {
        return self::success(
            data: $items ?? $paginator->items(),
            message: $message,
            status: 200,
            meta: [
                'pagination' => [
                    'current_page' => $paginator->currentPage(),
                    'per_page' => $paginator->perPage(),
                    'total' => $paginator->total(),
                    'last_page' => $paginator->lastPage(),
                ],
            ]
        );
    }

    public static function error(
        string $message,
        string $errorCode = 'ERROR',
        int $status = 400,
        array $errors = [],
    ): JsonResponse {
        $payload = [
            'success' => false,
            'message' => $message,
            'error_code' => $errorCode,
            'request_id' => request()->attributes->get('request_id'),
        ];

        if ($errors !== []) {
            $payload['errors'] = $errors;
        }

        return response()->json($payload, $status);
    }
}

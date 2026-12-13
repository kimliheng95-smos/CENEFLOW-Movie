<?php

namespace App\Modules\Users\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Notification;
use App\Modules\Users\Resources\NotificationResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $paginator = Notification::query()
            ->where('user_id', $request->user()->id)
            ->orderByDesc('id')
            ->paginate(20);

        return ApiResponse::paginated($paginator, NotificationResource::collection($paginator));
    }

    public function markRead(Request $request, Notification $notification): JsonResponse
    {
        if ((int) $notification->user_id !== (int) $request->user()->id) {
            return ApiResponse::error('Forbidden.', 'FORBIDDEN', 403);
        }

        if ($notification->read_at === null) {
            $notification->forceFill(['read_at' => now('UTC')])->save();
        }

        return ApiResponse::success(new NotificationResource($notification), 'Notification marked as read.');
    }
}

<?php

namespace App\Services;

use App\Models\DeviceToken;
use App\Models\Notification;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FcmNotificationService
{
    public function sendToUser(int $userId, string $type, string $title, string $body, array $data = []): Notification
    {
        $notification = Notification::query()->create([
            'user_id' => $userId,
            'type' => $type,
            'title' => $title,
            'body' => $body,
            'data' => $data,
            'channel' => 'FCM',
            'created_at' => now('UTC'),
        ]);

        $tokens = DeviceToken::query()
            ->where('user_id', $userId)
            ->where('is_active', true)
            ->pluck('fcm_token')
            ->all();

        $serverKey = env('FCM_SERVER_KEY');
        if ($tokens !== [] && ! empty($serverKey)) {
            try {
                Http::withHeaders([
                    'Authorization' => 'key='.$serverKey,
                    'Content-Type' => 'application/json',
                ])->timeout(5)->post('https://fcm.googleapis.com/fcm/send', [
                    'registration_ids' => $tokens,
                    'notification' => [
                        'title' => $title,
                        'body' => $body,
                    ],
                    'data' => $data,
                ]);
            } catch (\Throwable $e) {
                Log::warning('FCM push failed; in-app notification retained.', [
                    'user_id' => $userId,
                    'error' => $e->getMessage(),
                ]);
            }
        } else {
            Log::info('CINEFLOW notification queued/recorded (FCM dry-run).', [
                'user_id' => $userId,
                'type' => $type,
                'title' => $title,
                'device_count' => count($tokens),
            ]);
        }

        return $notification;
    }
}

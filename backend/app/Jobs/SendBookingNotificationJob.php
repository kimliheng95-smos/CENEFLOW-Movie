<?php

namespace App\Jobs;

use App\Services\FcmNotificationService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendBookingNotificationJob implements ShouldQueue
{
    use Queueable;

    public function __construct(
        public readonly int $userId,
        public readonly string $type,
        public readonly string $title,
        public readonly string $body,
        public readonly array $data = [],
    ) {}

    public function handle(FcmNotificationService $fcmService): void
    {
        $fcmService->sendToUser(
            userId: $this->userId,
            type: $this->type,
            title: $this->title,
            body: $this->body,
            data: $this->data,
        );
    }
}

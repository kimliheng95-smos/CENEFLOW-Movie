<?php

namespace App\Events;

use Illuminate\Broadcasting\Channel;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class PaymentStatusUpdated implements ShouldBroadcast
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(
        public readonly string $bookingCode,
        public readonly string $paymentUuid,
        public readonly string $status,
    ) {}

    public function broadcastOn(): array
    {
        return [
            new Channel("booking.{$this->bookingCode}"),
        ];
    }

    public function broadcastAs(): string
    {
        return 'payment.status.updated';
    }
}

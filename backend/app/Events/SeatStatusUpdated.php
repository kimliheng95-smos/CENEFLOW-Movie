<?php

namespace App\Events;

use Illuminate\Broadcasting\Channel;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class SeatStatusUpdated implements ShouldBroadcast
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(
        public readonly int $showtimeId,
        public readonly array $seatIds,
        public readonly string $status,
    ) {}

    public function broadcastOn(): array
    {
        return [
            new Channel("showtime.{$this->showtimeId}"),
        ];
    }

    public function broadcastAs(): string
    {
        return 'seat.status.updated';
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ShowtimeSeat extends Model
{
    protected $fillable = [
        'showtime_id',
        'seat_id',
        'seat_type',
        'price_usd',
        'status',
        'held_by',
        'held_until',
        'blocked_reason',
        'version',
    ];

    protected function casts(): array
    {
        return [
            'price_usd' => 'float',
            'held_until' => 'datetime',
            'version' => 'integer',
        ];
    }

    public function showtime(): BelongsTo
    {
        return $this->belongsTo(Showtime::class);
    }

    public function seat(): BelongsTo
    {
        return $this->belongsTo(Seat::class);
    }

    public function heldBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'held_by');
    }
}

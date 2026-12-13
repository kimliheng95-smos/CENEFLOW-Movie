<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PromotionUsage extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'promotion_id',
        'user_id',
        'booking_id',
        'discount_usd',
        'created_at',
    ];

    protected function casts(): array
    {
        return [
            'discount_usd' => 'float',
            'created_at' => 'datetime',
        ];
    }

    public function promotion(): BelongsTo
    {
        return $this->belongsTo(Promotion::class);
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Payment extends Model
{
    protected $fillable = [
        'uuid',
        'booking_id',
        'user_id',
        'branch_id',
        'provider',
        'currency',
        'amount',
        'exchange_rate',
        'amount_usd',
        'request_key',
        'transaction_ref',
        'khqr_payload',
        'khqr_md5',
        'status',
        'expires_at',
        'paid_at',
        'refunded_at',
        'refund_reason',
        'metadata',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'float',
            'exchange_rate' => 'float',
            'amount_usd' => 'float',
            'expires_at' => 'datetime',
            'paid_at' => 'datetime',
            'refunded_at' => 'datetime',
            'metadata' => 'array',
        ];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function webhooks(): HasMany
    {
        return $this->hasMany(PaymentWebhook::class);
    }
}

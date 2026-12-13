<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PaymentWebhook extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'payment_id',
        'provider',
        'event_id',
        'payload_hash',
        'is_verified',
        'status',
        'error_message',
        'payload',
        'headers',
        'processed_at',
        'created_at',
    ];

    protected function casts(): array
    {
        return [
            'is_verified' => 'boolean',
            'payload' => 'array',
            'headers' => 'array',
            'processed_at' => 'datetime',
            'created_at' => 'datetime',
        ];
    }

    public function payment(): BelongsTo
    {
        return $this->belongsTo(Payment::class);
    }
}

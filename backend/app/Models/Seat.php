<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class Seat extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'theater_id',
        'row_label',
        'seat_number',
        'seat_code',
        'row_index',
        'col_index',
        'seat_type',
        'price_multiplier',
        'extra_price_usd',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'seat_number' => 'integer',
            'row_index' => 'integer',
            'col_index' => 'integer',
            'price_multiplier' => 'float',
            'extra_price_usd' => 'float',
            'is_active' => 'boolean',
        ];
    }

    public function theater(): BelongsTo
    {
        return $this->belongsTo(Theater::class);
    }
}

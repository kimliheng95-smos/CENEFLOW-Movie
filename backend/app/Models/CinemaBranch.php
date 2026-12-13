<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class CinemaBranch extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'cinema_id',
        'code',
        'name',
        'city',
        'address',
        'phone',
        'latitude',
        'longitude',
        'timezone',
        'opening_hours',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'float',
            'longitude' => 'float',
            'opening_hours' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function cinema(): BelongsTo
    {
        return $this->belongsTo(Cinema::class);
    }

    public function theaters(): HasMany
    {
        return $this->hasMany(Theater::class, 'branch_id');
    }

    public function showtimes(): HasMany
    {
        return $this->hasMany(Showtime::class, 'branch_id');
    }
}

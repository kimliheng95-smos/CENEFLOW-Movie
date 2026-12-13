<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Setting extends Model
{
    protected $fillable = [
        'key',
        'value',
        'type',
        'description',
    ];

    public static function getValue(string $key, mixed $default = null): mixed
    {
        $record = static::query()->where('key', $key)->first();
        if (! $record) {
            return $default;
        }

        return match ($record->type) {
            'INT' => (int) $record->value,
            'DECIMAL' => (float) $record->value,
            'BOOL' => filter_var($record->value, FILTER_VALIDATE_BOOLEAN),
            'JSON' => json_decode($record->value, true),
            default => $record->value,
        };
    }
}

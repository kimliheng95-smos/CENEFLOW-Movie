<?php

namespace App\Services;

use App\Models\Setting;

class CurrencyConverter
{
    public function exchangeRate(): float
    {
        return (float) Setting::getValue('usd_to_khr_rate', config('cineflow.currency.usd_to_khr_rate', 4100));
    }

    public function roundingUnit(): int
    {
        return max(1, (int) Setting::getValue('khr_rounding_unit', config('cineflow.currency.khr_rounding_unit', 100)));
    }

    public function usdToKhr(float $amountUsd, ?float $rate = null, ?int $roundingUnit = null): int
    {
        $resolvedRate = $rate ?? $this->exchangeRate();
        $unit = max(1, $roundingUnit ?? $this->roundingUnit());
        $raw = $amountUsd * $resolvedRate;

        return (int) (round($raw / $unit) * $unit);
    }
}

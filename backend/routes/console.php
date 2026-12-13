<?php

use App\Jobs\ReleaseExpiredSeatHoldsJob;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('cineflow:release-expired-holds', function (ReleaseExpiredSeatHoldsJob $job) {
    $released = $job->handle();
    $this->info("Released {$released} expired seat holds / unpaid bookings.");
})->purpose('Release expired seat holds and unpaid pending bookings');

Schedule::command('cineflow:release-expired-holds')->everyMinute()->withoutOverlapping();

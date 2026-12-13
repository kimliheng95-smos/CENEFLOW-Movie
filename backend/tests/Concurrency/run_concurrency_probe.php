<?php

/**
 * CINEFLOW Real Multi-Process MariaDB Concurrency Probe (CT-01 & CT-08).
 *
 * Usage:
 *   php tests/Concurrency/run_concurrency_probe.php worker-hold <user_id> <showtime_id> <seat_id> <start_epoch>
 *   php tests/Concurrency/run_concurrency_probe.php worker-scan <staff_id> <qr_payload> <start_epoch>
 *   php tests/Concurrency/run_concurrency_probe.php
 */

require __DIR__.'/../../vendor/autoload.php';

$app = require __DIR__.'/../../bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

use App\Exceptions\DomainException;
use App\Models\Booking;
use App\Models\Role;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\Ticket;
use App\Models\User;
use App\Modules\Bookings\Services\BookingService;
use App\Modules\Bookings\Services\SeatHoldService;
use App\Modules\Payments\Services\PaymentVerificationService;
use App\Modules\Tickets\Services\TicketCheckInService;
use App\Modules\Tickets\Services\TicketIssuanceService;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

$mode = $argv[1] ?? 'orchestrate';

if ($mode === 'worker-hold') {
    $userId = (int) $argv[2];
    $showtimeId = (int) $argv[3];
    $seatId = (int) $argv[4];
    $startAt = (float) $argv[5];

    while (microtime(true) < $startAt) {
        usleep(1000);
    }

    try {
        $user = User::query()->findOrFail($userId);
        app(SeatHoldService::class)->holdSeats($user, $showtimeId, [$seatId]);
        echo "WIN:{$userId}\n";
        exit(0);
    } catch (DomainException $e) {
        echo "REJECT:{$userId}:{$e->errorCode}\n";
        exit(0);
    } catch (Throwable $e) {
        echo "ERROR:{$userId}:{$e->getMessage()}\n";
        exit(1);
    }
}

if ($mode === 'worker-scan') {
    $staffId = (int) $argv[2];
    $qrPayload = (string) $argv[3];
    $startAt = (float) $argv[4];

    while (microtime(true) < $startAt) {
        usleep(1000);
    }

    try {
        $staff = User::query()->with('roles.permissions')->findOrFail($staffId);
        app(TicketCheckInService::class)->validateAndCheckIn($staff, $qrPayload, 'Concurrency-Probe');
        echo "SCAN_WIN\n";
        exit(0);
    } catch (DomainException $e) {
        echo "SCAN_REJECT:{$e->errorCode}\n";
        exit(0);
    } catch (Throwable $e) {
        echo "SCAN_ERROR:{$e->getMessage()}\n";
        exit(1);
    }
}

// ============================================================================
// ORCHESTRATOR: Spawn 10 concurrent seat-hold workers + 5 concurrent scan workers
// ============================================================================

$showtime = Showtime::query()->where('status', 'ON_SALE')->where('starts_at', '>', now('UTC'))->firstOrFail();
$targetShowtimeSeat = ShowtimeSeat::query()->where('showtime_id', $showtime->id)->where('status', 'AVAILABLE')->firstOrFail();
$customerRoleId = Role::query()->where('slug', 'customer')->value('id');

$userIds = [];
for ($i = 1; $i <= 10; $i++) {
    $u = User::query()->firstOrCreate(
        ['email' => "race{$i}@cineflow.local"],
        [
            'uuid' => (string) Str::uuid(),
            'full_name' => "Race Customer {$i}",
            'password' => Hash::make('Password123!'),
            'status' => 'ACTIVE',
        ]
    );
    $u->roles()->syncWithoutDetaching([$customerRoleId => ['created_at' => now('UTC')]]);
    $userIds[] = $u->id;
}

$phpBinary = PHP_BINARY;
$scriptPath = __FILE__;
$barrier = microtime(true) + 1.2;

$procs = [];
$pipesList = [];
foreach ($userIds as $uid) {
    $cmd = "\"{$phpBinary}\" \"{$scriptPath}\" worker-hold {$uid} {$showtime->id} {$targetShowtimeSeat->seat_id} {$barrier}";
    $procs[$uid] = proc_open($cmd, [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ], $pipes);
    $pipesList[$uid] = $pipes;
}

$holdResults = [];
foreach ($procs as $uid => $proc) {
    $out = trim(stream_get_contents($pipesList[$uid][1]));
    $err = trim(stream_get_contents($pipesList[$uid][2]));
    fclose($pipesList[$uid][0]);
    fclose($pipesList[$uid][1]);
    fclose($pipesList[$uid][2]);
    proc_close($proc);
    $holdResults[] = $out !== '' ? $out : "ERR:{$err}";
}

$wins = array_values(array_filter($holdResults, fn ($r) => str_starts_with($r, 'WIN:')));
$rejects = array_values(array_filter($holdResults, fn ($r) => str_contains($r, ':SEAT_ALREADY_RESERVED')));

echo "=== CT-01: 10-User Parallel Seat Hold Probe (MariaDB InnoDB FOR UPDATE) ===\n";
echo 'Wins: '.count($wins).' | Rejected (SEAT_ALREADY_RESERVED): '.count($rejects)."\n";
foreach ($holdResults as $line) {
    echo "  - {$line}\n";
}

if (count($wins) !== 1 || count($rejects) !== 9) {
    fwrite(STDERR, "FAILED CT-01: Expected 1 win and 9 SEAT_ALREADY_RESERVED rejections.\n");
    exit(1);
}

// Now convert winning hold -> confirmed booking -> active QR ticket, then spawn 5 concurrent scans!
$winnerId = (int) explode(':', $wins[0])[1];
$winner = User::query()->findOrFail($winnerId);
$hold = \App\Models\SeatHold::query()
    ->where('user_id', $winnerId)
    ->where('showtime_id', $showtime->id)
    ->where('status', 'ACTIVE')
    ->latest('id')
    ->firstOrFail();

$checkout = app(BookingService::class)->createFromHold(
    user: $winner,
    holdUuid: $hold->uuid,
    currency: 'USD',
    promoCode: null,
    idempotencyKey: 'probe_'.Str::uuid(),
);
app(PaymentVerificationService::class)->simulateSandbox($checkout['payment'], 'PAID');

$ticket = Ticket::query()->where('booking_id', $checkout['booking']->id)->firstOrFail();
$qrPayload = app(TicketIssuanceService::class)->buildQrPayload($ticket);

// Move showtime starts_at temporarily into check-in window (within 30 mins) for probe
$showtime->update([
    'starts_at' => now('UTC')->addMinutes(20),
    'ends_at' => now('UTC')->addMinutes(140),
]);

$staff = User::query()->where('branch_id', $showtime->branch_id)->firstOrFail();
$scanBarrier = microtime(true) + 1.0;

$scanProcs = [];
$scanPipes = [];
for ($s = 1; $s <= 5; $s++) {
    $cmd = "\"{$phpBinary}\" \"{$scriptPath}\" worker-scan {$staff->id} \"{$qrPayload}\" {$scanBarrier}";
    $scanProcs[$s] = proc_open($cmd, [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ], $pipes);
    $scanPipes[$s] = $pipes;
}

$scanResults = [];
foreach ($scanProcs as $s => $proc) {
    $out = trim(stream_get_contents($scanPipes[$s][1]));
    $err = trim(stream_get_contents($scanPipes[$s][2]));
    fclose($scanPipes[$s][0]);
    fclose($scanPipes[$s][1]);
    fclose($scanPipes[$s][2]);
    proc_close($proc);
    $scanResults[] = $out !== '' ? $out : "ERR:{$err}";
}

$scanWins = array_values(array_filter($scanResults, fn ($r) => $r === 'SCAN_WIN'));
$scanRejects = array_values(array_filter($scanResults, fn ($r) => $r === 'SCAN_REJECT:TICKET_ALREADY_USED'));

echo "\n=== CT-08: 5-Device Parallel QR Ticket Scan Probe ===\n";
echo 'Check-In Wins: '.count($scanWins).' | Rejected (TICKET_ALREADY_USED): '.count($scanRejects)."\n";
foreach ($scanResults as $line) {
    echo "  - {$line}\n";
}

if (count($scanWins) !== 1 || count($scanRejects) !== 4) {
    fwrite(STDERR, "FAILED CT-08: Expected 1 check-in win and 4 TICKET_ALREADY_USED rejections.\n");
    exit(1);
}

echo "\nCONCURRENCY PROBE PASSED 100%!\n";

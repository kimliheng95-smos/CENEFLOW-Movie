<?php

namespace App\Modules\Bookings\Services;

use App\Events\SeatStatusUpdated;
use App\Exceptions\DomainException;
use App\Jobs\ReleaseExpiredSeatHoldsJob;
use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Payment;
use App\Models\Promotion;
use App\Models\PromotionUsage;
use App\Models\SeatHold;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\User;
use App\Modules\Payments\Services\PaymentVerificationService;
use App\Services\AuditLogger;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class BookingService
{
    public function __construct(
        private readonly PaymentVerificationService $paymentService,
        private readonly AuditLogger $auditLogger,
    ) {}

    public function validatePromotion(User $user, float $subtotalUsd, string $code, bool $lockForUpdate = false): array
    {
        $now = now('UTC');
        $query = Promotion::query()->where('code', strtoupper(trim($code)));
        if ($lockForUpdate) {
            $query->lockForUpdate();
        }

        $promo = $query->first();
        if (! $promo || ! $promo->is_active) {
            throw new DomainException('Promotion code is invalid or inactive.', 'PROMO_INVALID', 422);
        }

        if ($now->lt($promo->starts_at) || $now->gt($promo->ends_at)) {
            throw new DomainException('Promotion code is not currently valid.', 'PROMO_EXPIRED', 422);
        }

        if ($promo->usage_limit !== null && $promo->used_count >= $promo->usage_limit) {
            throw new DomainException('Promotion usage limit has been reached.', 'PROMO_EXHAUSTED', 422);
        }

        $userUsages = PromotionUsage::query()
            ->where('promotion_id', $promo->id)
            ->where('user_id', $user->id)
            ->count();

        if ($userUsages >= $promo->limit_per_user) {
            throw new DomainException('You have already used this promotion the maximum allowed times.', 'PROMO_USER_LIMIT', 422);
        }

        if ($subtotalUsd < (float) $promo->min_order_usd) {
            throw new DomainException(
                "Minimum order of \${$promo->min_order_usd} required for this promo.",
                'PROMO_MIN_ORDER',
                422
            );
        }

        $discount = $promo->discount_type === 'PERCENTAGE'
            ? round($subtotalUsd * ((float) $promo->discount_value / 100), 2)
            : round((float) $promo->discount_value, 2);

        if ($promo->max_discount_usd !== null) {
            $discount = min($discount, (float) $promo->max_discount_usd);
        }

        $discount = min($discount, $subtotalUsd);

        return [
            'promotion' => $promo,
            'discount_usd' => round($discount, 2),
        ];
    }

    public function createFromHold(
        User $user,
        string $holdUuid,
        string $currency,
        ?string $promoCode,
        string $idempotencyKey,
    ): array {
        $existingPayment = Payment::query()
            ->with(['booking.bookingSeats', 'booking.showtime.movie', 'booking.showtime.theater', 'booking.showtime.branch'])
            ->where('request_key', $idempotencyKey)
            ->first();

        if ($existingPayment) {
            if ((int) $existingPayment->user_id !== (int) $user->id) {
                throw new DomainException('Duplicate idempotency key.', 'FORBIDDEN', 403);
            }

            return [
                'booking' => $existingPayment->booking,
                'payment' => $existingPayment,
            ];
        }

        $now = now('UTC');
        $holdPreview = SeatHold::query()->where('uuid', $holdUuid)->firstOrFail();

        if ((int) $holdPreview->user_id !== (int) $user->id) {
            throw new DomainException('You do not own this seat hold.', 'FORBIDDEN', 403);
        }

        if ($holdPreview->status !== 'ACTIVE' || $holdPreview->expires_at->lte($now)) {
            if ($holdPreview->status === 'ACTIVE' && $holdPreview->expires_at->lte($now)) {
                app(ReleaseExpiredSeatHoldsJob::class)->handle();
            }

            throw new DomainException('Your seat hold has expired. Please select seats again.', 'HOLD_EXPIRED', 410);
        }

        return DB::transaction(function () use ($user, $holdUuid, $currency, $promoCode, $idempotencyKey, $now) {
            $hold = SeatHold::query()->where('uuid', $holdUuid)->lockForUpdate()->firstOrFail();

            if ($hold->status !== 'ACTIVE' || $hold->expires_at->lte($now)) {
                throw new DomainException('Your seat hold has expired. Please select seats again.', 'HOLD_EXPIRED', 410);
            }

            $showtime = Showtime::query()->findOrFail($hold->showtime_id);
            if ($now->gte($showtime->starts_at)) {
                throw new DomainException('Showtime has already started.', 'SHOWTIME_STARTED', 422);
            }

            $seatIds = collect($hold->seat_ids)->map(fn ($id) => (int) $id)->sort()->values()->all();
            $showtimeSeats = ShowtimeSeat::query()
                ->with('seat')
                ->where('showtime_id', $showtime->id)
                ->whereIn('seat_id', $seatIds)
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            $notHeldByUser = $showtimeSeats->contains(
                fn (ShowtimeSeat $ss) => $ss->status !== 'HELD' || (int) $ss->held_by !== (int) $user->id
            );

            if ($showtimeSeats->count() !== count($seatIds) || $notHeldByUser) {
                throw new DomainException('Selected seats are no longer held by you.', 'SEAT_ALREADY_RESERVED', 409);
            }

            $subtotalUsd = round((float) $showtimeSeats->sum('price_usd'), 2);
            $discountUsd = 0.00;
            $promotionId = null;

            if (! empty($promoCode)) {
                $promoResult = $this->validatePromotion($user, $subtotalUsd, $promoCode, lockForUpdate: true);
                $promotionId = $promoResult['promotion']->id;
                $discountUsd = $promoResult['discount_usd'];
            }

            $totalUsd = round(max(0, $subtotalUsd - $discountUsd), 2);

            $booking = Booking::query()->create([
                'booking_code' => $this->generateBookingCode(),
                'user_id' => $user->id,
                'showtime_id' => $showtime->id,
                'branch_id' => $showtime->branch_id,
                'seat_hold_id' => $hold->id,
                'promotion_id' => $promotionId,
                'seat_count' => $showtimeSeats->count(),
                'subtotal_usd' => $subtotalUsd,
                'discount_usd' => $discountUsd,
                'total_usd' => $totalUsd,
                'status' => 'PENDING',
                'expires_at' => $hold->expires_at,
            ]);

            foreach ($showtimeSeats as $ss) {
                BookingSeat::query()->create([
                    'booking_id' => $booking->id,
                    'showtime_id' => $showtime->id,
                    'seat_id' => $ss->seat_id,
                    'seat_code' => $ss->seat->seat_code,
                    'seat_type' => $ss->seat_type,
                    'price_usd' => $ss->price_usd,
                    'status' => 'PENDING',
                ]);
            }

            $hold->update(['status' => 'CONVERTED']);

            $payment = $this->paymentService->createChargeForBooking($booking, $currency, $idempotencyKey);

            $booking->load(['bookingSeats', 'showtime.movie', 'showtime.theater', 'showtime.branch']);

            return [
                'booking' => $booking,
                'payment' => $payment,
            ];
        });
    }

    public function cancelPendingBooking(User $user, Booking $booking): Booking
    {
        if ((int) $booking->user_id !== (int) $user->id && ! $user->isSuperAdmin()) {
            throw new DomainException('Forbidden.', 'FORBIDDEN', 403);
        }

        return $this->releasePendingBookingInternal($booking, 'Cancelled by customer.');
    }

    public function adminReleaseHold(User $actor, Booking $booking, string $reason): Booking
    {
        if (! $actor->canAccessBranch($booking->branch_id)) {
            throw new DomainException('Cannot manage booking from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $released = $this->releasePendingBookingInternal($booking, $reason);

        $this->auditLogger->log(
            action: 'booking.hold_released',
            entityType: 'bookings',
            entityId: $released->id,
            oldValues: ['status' => 'PENDING'],
            newValues: ['status' => 'CANCELLED', 'reason' => $reason],
            branchId: $released->branch_id,
            actor: $actor,
        );

        return $released;
    }

    private function releasePendingBookingInternal(Booking $booking, string $reason): Booking
    {
        if ($booking->status !== 'PENDING') {
            throw new DomainException('Only PENDING bookings can be cancelled or released.', 'BOOKING_NOT_PENDING', 422);
        }

        return DB::transaction(function () use ($booking, $reason) {
            $now = now('UTC');
            $locked = Booking::query()->where('id', $booking->id)->lockForUpdate()->firstOrFail();

            if ($locked->status !== 'PENDING') {
                throw new DomainException('Booking is no longer pending.', 'BOOKING_NOT_PENDING', 422);
            }

            $seatIds = BookingSeat::query()
                ->where('booking_id', $locked->id)
                ->pluck('seat_id')
                ->map(fn ($id) => (int) $id)
                ->sort()
                ->values()
                ->all();

            $lockedSeats = ShowtimeSeat::query()
                ->where('showtime_id', $locked->showtime_id)
                ->whereIn('seat_id', $seatIds)
                ->where('status', 'HELD')
                ->orderBy('id')
                ->lockForUpdate()
                ->get(['id']);

            if ($lockedSeats->isNotEmpty()) {
                ShowtimeSeat::query()
                    ->whereIn('id', $lockedSeats->pluck('id'))
                    ->update([
                        'status' => 'AVAILABLE',
                        'held_by' => null,
                        'held_until' => null,
                        'updated_at' => $now,
                    ]);
            }

            $locked->update([
                'status' => 'CANCELLED',
                'cancelled_at' => $now,
                'cancel_reason' => $reason,
            ]);

            BookingSeat::query()
                ->where('booking_id', $locked->id)
                ->update(['status' => 'CANCELLED', 'updated_at' => $now]);

            Payment::query()
                ->where('booking_id', $locked->id)
                ->whereIn('status', ['INITIATED', 'PENDING'])
                ->update(['status' => 'CANCELLED', 'updated_at' => $now]);

            if ($locked->seat_hold_id) {
                SeatHold::query()
                    ->where('id', $locked->seat_hold_id)
                    ->where('status', 'ACTIVE')
                    ->update(['status' => 'RELEASED', 'released_at' => $now]);
            }

            event(new SeatStatusUpdated($locked->showtime_id, $seatIds, 'AVAILABLE'));

            return $locked->fresh(['bookingSeats', 'payments']);
        });
    }

    private function generateBookingCode(): string
    {
        $date = now('UTC')->format('Ymd');
        do {
            $code = "CF-{$date}-".strtoupper(Str::random(6));
        } while (Booking::query()->where('booking_code', $code)->exists());

        return $code;
    }
}

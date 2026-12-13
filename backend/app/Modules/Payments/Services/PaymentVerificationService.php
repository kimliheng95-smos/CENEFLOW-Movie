<?php

namespace App\Modules\Payments\Services;

use App\Events\PaymentStatusUpdated;
use App\Events\SeatStatusUpdated;
use App\Exceptions\DomainException;
use App\Jobs\SendBookingNotificationJob;
use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Payment;
use App\Models\PaymentWebhook;
use App\Models\Promotion;
use App\Models\PromotionUsage;
use App\Models\ShowtimeSeat;
use App\Models\Ticket;
use App\Models\User;
use App\Modules\Tickets\Services\TicketIssuanceService;
use App\Services\AuditLogger;
use App\Services\CurrencyConverter;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PaymentVerificationService
{
    public function __construct(
        private readonly PaymentGatewayManager $gatewayManager,
        private readonly CurrencyConverter $currencyConverter,
        private readonly TicketIssuanceService $ticketIssuanceService,
        private readonly AuditLogger $auditLogger,
    ) {}

    public function createChargeForBooking(Booking $booking, string $currency, string $idempotencyKey): Payment
    {
        $gateway = $this->gatewayManager->activeGateway();
        $exchangeRate = $this->currencyConverter->exchangeRate();

        $amount = $currency === 'KHR'
            ? (float) $this->currencyConverter->usdToKhr((float) $booking->total_usd, $exchangeRate)
            : round((float) $booking->total_usd, 2);

        $reference = 'CFPAY-'.strtoupper(Str::random(12));
        $charge = $gateway->createQrCharge($booking, $amount, $currency, $reference);

        return Payment::query()->create([
            'uuid' => (string) Str::uuid(),
            'booking_id' => $booking->id,
            'user_id' => $booking->user_id,
            'branch_id' => $booking->branch_id,
            'provider' => $charge->provider,
            'currency' => $currency,
            'amount' => $amount,
            'exchange_rate' => $exchangeRate,
            'amount_usd' => $booking->total_usd,
            'request_key' => $idempotencyKey,
            'transaction_ref' => $charge->providerReference,
            'khqr_payload' => $charge->khqrPayload,
            'khqr_md5' => $charge->khqrMd5,
            'status' => 'PENDING',
            'expires_at' => $booking->expires_at,
        ]);
    }

    public function checkAndSyncPaymentStatus(Payment $payment): Payment
    {
        if (in_array($payment->status, ['PAID', 'REFUNDED', 'CANCELLED'], true)) {
            return $payment->fresh('booking.ticket');
        }

        if ($payment->status === 'PENDING' && $payment->expires_at && $payment->expires_at->lte(now('UTC'))) {
            return $this->markPaymentFailedOrExpired($payment, 'EXPIRED', 'Payment window expired.');
        }

        $gateway = $this->gatewayManager->gatewayForProvider($payment->provider);
        $verification = $gateway->queryTransactionStatus($payment);

        if ($verification->status === 'PAID') {
            $this->assertAmountMatches($payment, $verification->verifiedAmount, $verification->verifiedCurrency);

            return $this->confirmPaymentTransaction(
                $payment->id,
                $verification->providerReference ?? $payment->transaction_ref ?? ('VER-'.$payment->id)
            );
        }

        if (in_array($verification->status, ['FAILED', 'EXPIRED', 'CANCELLED'], true)) {
            return $this->markPaymentFailedOrExpired($payment, $verification->status, $verification->failureReason);
        }

        return $payment->fresh('booking.ticket');
    }

    public function simulateSandbox(Payment $payment, string $outcome): Payment
    {
        if (app()->isProduction() || config('cineflow.payment.mode') !== 'sandbox') {
            throw new DomainException('Sandbox simulation is disabled in production mode.', 'SANDBOX_DISABLED', 403);
        }

        if ($payment->status === 'PAID') {
            return $payment->fresh('booking.ticket');
        }

        return match (strtoupper($outcome)) {
            'PAID' => $this->confirmPaymentTransaction($payment->id, $payment->transaction_ref ?? ('SBX-'.$payment->id)),
            'FAILED' => $this->markPaymentFailedOrExpired($payment, 'FAILED', 'Simulated payment decline.'),
            'EXPIRED' => $this->markPaymentFailedOrExpired($payment, 'EXPIRED', 'Simulated payment expiration.'),
            default => throw new DomainException('Unsupported sandbox outcome.', 'VALIDATION_ERROR', 422),
        };
    }

    public function processWebhook(string $provider, Request $request): array
    {
        $gateway = $this->gatewayManager->gatewayForProvider($provider);
        $parsed = $gateway->verifyAndParseWebhook($request);
        $rawBody = $request->getContent();
        $payloadHash = hash('sha256', $rawBody);

        if (! $parsed->signatureValid) {
            PaymentWebhook::query()->create([
                'provider' => strtoupper($provider),
                'event_id' => null, // Never allow unverified payloads to occupy provider+event_id uniqueness
                'payload_hash' => $payloadHash,
                'is_verified' => false,
                'status' => 'FAILED',
                'error_message' => 'Invalid webhook HMAC signature.',
                'payload' => $request->all(),
                'created_at' => now('UTC'),
            ]);

            throw new DomainException('Invalid webhook signature.', 'INVALID_WEBHOOK_SIGNATURE', 401);
        }

        if ($parsed->externalEventId !== null) {
            $duplicate = PaymentWebhook::query()
                ->where('provider', strtoupper($provider))
                ->where('event_id', $parsed->externalEventId)
                ->where('is_verified', true)
                ->first();

            if ($duplicate) {
                return ['already_processed' => true, 'webhook_id' => $duplicate->id];
            }
        }

        $payment = Payment::query()
            ->when($parsed->providerReference, fn ($q) => $q->where('transaction_ref', $parsed->providerReference))
            ->when(! $parsed->providerReference && $parsed->khqrMd5, fn ($q) => $q->where('khqr_md5', $parsed->khqrMd5))
            ->first();

        $webhook = PaymentWebhook::query()->create([
            'payment_id' => $payment?->id,
            'provider' => strtoupper($provider),
            'event_id' => $parsed->externalEventId,
            'payload_hash' => $payloadHash,
            'is_verified' => true,
            'status' => 'RECEIVED',
            'payload' => $request->all(),
            'created_at' => now('UTC'),
        ]);

        if (! $payment) {
            $webhook->update(['status' => 'FAILED', 'error_message' => 'Payment record not found.']);

            throw new DomainException('Payment reference not found.', 'RESOURCE_NOT_FOUND', 404);
        }

        if ($payment->status === 'PAID') {
            $webhook->update(['status' => 'IGNORED_DUPLICATE', 'processed_at' => now('UTC')]);

            return ['already_processed' => true, 'payment_uuid' => $payment->uuid];
        }

        if ($parsed->status === 'PAID') {
            $this->assertAmountMatches($payment, $parsed->amount, $parsed->currency);
            $updated = $this->confirmPaymentTransaction(
                $payment->id,
                $parsed->providerReference ?? $payment->transaction_ref ?? ('WH-'.$webhook->id)
            );
            $webhook->update(['status' => 'PROCESSED', 'processed_at' => now('UTC')]);

            return ['already_processed' => false, 'payment' => $updated];
        }

        if (in_array($parsed->status, ['FAILED', 'EXPIRED', 'CANCELLED'], true)) {
            $updated = $this->markPaymentFailedOrExpired($payment, $parsed->status, 'Webhook reported '.$parsed->status);
            $webhook->update(['status' => 'PROCESSED', 'processed_at' => now('UTC')]);

            return ['already_processed' => false, 'payment' => $updated];
        }

        $webhook->update(['status' => 'PROCESSED', 'processed_at' => now('UTC')]);

        return ['already_processed' => false, 'payment' => $payment];
    }

    public function reconcile(User $actor, Payment $payment, ?string $note = null): Payment
    {
        if (! $actor->canAccessBranch($payment->branch_id)) {
            throw new DomainException('Cannot reconcile payments from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        if ($payment->status === 'PAID') {
            return $payment->fresh('booking.ticket');
        }

        $synced = $this->checkAndSyncPaymentStatus($payment);

        $this->auditLogger->log(
            action: 'payment.reconciled',
            entityType: 'payments',
            entityId: $payment->id,
            oldValues: ['status' => $payment->status],
            newValues: ['status' => $synced->status, 'note' => $note],
            branchId: $payment->branch_id,
            actor: $actor,
        );

        return $synced;
    }

    public function refund(User $actor, Payment $payment, string $reason): Payment
    {
        if (! $actor->canAccessBranch($payment->branch_id)) {
            throw new DomainException('Cannot refund payments from another branch.', 'BRANCH_FORBIDDEN', 403);
        }

        if ($payment->status !== 'PAID') {
            throw new DomainException('Only confirmed PAID payments can be refunded.', 'PAYMENT_NOT_REFUNDABLE', 422);
        }

        return DB::transaction(function () use ($actor, $payment, $reason) {
            $lockedPayment = Payment::query()->where('id', $payment->id)->lockForUpdate()->firstOrFail();
            if ($lockedPayment->status !== 'PAID') {
                throw new DomainException('Payment has already been refunded or altered.', 'PAYMENT_NOT_REFUNDABLE', 422);
            }

            $now = now('UTC');
            $booking = Booking::query()->with('showtime')->where('id', $lockedPayment->booking_id)->lockForUpdate()->firstOrFail();

            $lockedPayment->update([
                'status' => 'REFUNDED',
                'refunded_at' => $now,
                'refund_reason' => $reason,
            ]);

            $booking->update([
                'status' => 'REFUNDED',
                'cancelled_at' => $now,
                'cancel_reason' => $reason,
            ]);

            BookingSeat::query()
                ->where('booking_id', $booking->id)
                ->update(['status' => 'REFUNDED', 'updated_at' => $now]);

            Ticket::query()
                ->where('booking_id', $booking->id)
                ->where('status', 'ACTIVE')
                ->update(['status' => 'VOID', 'updated_at' => $now]);

            if ($booking->showtime && $booking->showtime->starts_at->gt($now)) {
                $seatIds = BookingSeat::query()->where('booking_id', $booking->id)->pluck('seat_id')->sort()->values()->all();
                $lockedSeats = ShowtimeSeat::query()
                    ->where('showtime_id', $booking->showtime_id)
                    ->whereIn('seat_id', $seatIds)
                    ->where('status', 'BOOKED')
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

                    event(new SeatStatusUpdated($booking->showtime_id, $seatIds, 'AVAILABLE'));
                }
            }

            $this->auditLogger->log(
                action: 'payment.refunded',
                entityType: 'payments',
                entityId: $lockedPayment->id,
                oldValues: ['status' => 'PAID', 'amount' => $lockedPayment->amount, 'currency' => $lockedPayment->currency],
                newValues: ['status' => 'REFUNDED', 'reason' => $reason],
                branchId: $lockedPayment->branch_id,
                actor: $actor,
            );

            return $lockedPayment->fresh('booking.ticket');
        });
    }

    private function confirmPaymentTransaction(int $paymentId, string $providerReference): Payment
    {
        return DB::transaction(function () use ($paymentId, $providerReference) {
            $now = now('UTC');
            $payment = Payment::query()->where('id', $paymentId)->lockForUpdate()->firstOrFail();

            if ($payment->status === 'PAID') {
                return $payment->fresh('booking.ticket');
            }

            $booking = Booking::query()->where('id', $payment->booking_id)->lockForUpdate()->firstOrFail();

            // Protect against late webhook arriving after hold already expired and seats were released
            if (in_array($booking->status, ['EXPIRED', 'CANCELLED'], true)) {
                $meta = $payment->metadata ?? [];
                $meta['late_payment_needs_refund'] = true;
                $meta['late_provider_reference'] = $providerReference;

                $payment->update([
                    'status' => 'FAILED',
                    'transaction_ref' => $providerReference,
                    'metadata' => $meta,
                ]);

                $this->auditLogger->log(
                    action: 'payment.late_after_expiry',
                    entityType: 'payments',
                    entityId: $payment->id,
                    newValues: ['booking_code' => $booking->booking_code, 'provider_reference' => $providerReference],
                    branchId: $payment->branch_id,
                );

                throw new DomainException(
                    'Booking expired before payment arrived; flagged for refund reconciliation.',
                    'BOOKING_EXPIRED',
                    410
                );
            }

            $seatIds = BookingSeat::query()
                ->where('booking_id', $booking->id)
                ->pluck('seat_id')
                ->map(fn ($id) => (int) $id)
                ->sort()
                ->values()
                ->all();

            $lockedSeats = ShowtimeSeat::query()
                ->where('showtime_id', $booking->showtime_id)
                ->whereIn('seat_id', $seatIds)
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            $conflict = $lockedSeats->contains(fn (ShowtimeSeat $ss) => $ss->status !== 'HELD' || (int) $ss->held_by !== (int) $booking->user_id);
            if ($conflict) {
                throw new DomainException('Held seats are no longer exclusively locked for this booking.', 'SEAT_ALREADY_RESERVED', 409);
            }

            ShowtimeSeat::query()
                ->whereIn('id', $lockedSeats->pluck('id'))
                ->update([
                    'status' => 'BOOKED',
                    'held_by' => null,
                    'held_until' => null,
                    'updated_at' => $now,
                ]);

            $payment->update([
                'status' => 'PAID',
                'transaction_ref' => $providerReference,
                'paid_at' => $now,
            ]);

            $booking->update([
                'status' => 'CONFIRMED',
                'confirmed_at' => $now,
            ]);

            BookingSeat::query()
                ->where('booking_id', $booking->id)
                ->update(['status' => 'CONFIRMED', 'updated_at' => $now]);

            if ($booking->promotion_id !== null) {
                PromotionUsage::query()->firstOrCreate(
                    ['booking_id' => $booking->id],
                    [
                        'promotion_id' => $booking->promotion_id,
                        'user_id' => $booking->user_id,
                        'discount_usd' => $booking->discount_usd,
                        'created_at' => $now,
                    ]
                );
                Promotion::query()->where('id', $booking->promotion_id)->increment('used_count');
            }

            $ticket = $this->ticketIssuanceService->issueForBooking($booking);

            event(new SeatStatusUpdated($booking->showtime_id, $seatIds, 'BOOKED'));
            event(new PaymentStatusUpdated($booking->booking_code, $payment->uuid, 'PAID'));

            SendBookingNotificationJob::dispatch(
                userId: $booking->user_id,
                type: 'BOOKING_CONFIRMED',
                title: 'Booking Confirmed!',
                body: "Your tickets ({$ticket->seat_labels}) for booking {$booking->booking_code} are ready.",
                data: ['booking_code' => $booking->booking_code, 'ticket_code' => $ticket->ticket_code]
            );

            return $payment->fresh('booking.ticket');
        });
    }

    private function markPaymentFailedOrExpired(Payment $payment, string $targetStatus, ?string $reason): Payment
    {
        return DB::transaction(function () use ($payment, $targetStatus, $reason) {
            $now = now('UTC');
            $lockedPayment = Payment::query()->where('id', $payment->id)->lockForUpdate()->firstOrFail();

            if (in_array($lockedPayment->status, ['PAID', 'REFUNDED'], true)) {
                return $lockedPayment->fresh('booking.ticket');
            }

            $lockedPayment->update(['status' => $targetStatus]);

            $booking = Booking::query()->where('id', $lockedPayment->booking_id)->lockForUpdate()->first();
            if ($booking && $booking->status === 'PENDING') {
                $bookingTarget = $targetStatus === 'EXPIRED' ? 'EXPIRED' : 'CANCELLED';
                $booking->update([
                    'status' => $bookingTarget,
                    'cancelled_at' => $now,
                    'cancel_reason' => $reason ?? "Payment {$targetStatus}.",
                ]);

                BookingSeat::query()
                    ->where('booking_id', $booking->id)
                    ->where('status', 'PENDING')
                    ->update(['status' => $bookingTarget, 'updated_at' => $now]);

                $seatIds = BookingSeat::query()->where('booking_id', $booking->id)->pluck('seat_id')->sort()->values()->all();
                $lockedSeats = ShowtimeSeat::query()
                    ->where('showtime_id', $booking->showtime_id)
                    ->whereIn('seat_id', $seatIds)
                    ->where('status', 'HELD')
                    ->where('held_by', $booking->user_id)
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

                    event(new SeatStatusUpdated($booking->showtime_id, $seatIds, 'AVAILABLE'));
                }

                event(new PaymentStatusUpdated($booking->booking_code, $lockedPayment->uuid, $targetStatus));
            }

            return $lockedPayment->fresh('booking.ticket');
        });
    }

    private function assertAmountMatches(Payment $payment, ?float $verifiedAmount, ?string $verifiedCurrency): void
    {
        if ($verifiedCurrency !== null && strtoupper($verifiedCurrency) !== strtoupper($payment->currency)) {
            throw new DomainException('Verified currency does not match payment currency.', 'PAYMENT_CURRENCY_MISMATCH', 422);
        }

        if ($verifiedAmount !== null && abs($verifiedAmount - (float) $payment->amount) > 0.01) {
            throw new DomainException('Verified amount does not match expected payment total.', 'PAYMENT_AMOUNT_MISMATCH', 422);
        }
    }
}

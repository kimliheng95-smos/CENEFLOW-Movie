<?php

namespace App\Modules\Payments\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'payment_uuid' => $this->uuid,
            'booking_id' => $this->booking_id,
            'booking_code' => $this->whenLoaded('booking', fn () => $this->booking?->booking_code),
            'customer' => $this->whenLoaded('user', fn () => $this->user ? [
                'id' => $this->user->id,
                'full_name' => $this->user->full_name,
                'email' => $this->user->email,
                'phone' => $this->user->phone,
            ] : null),
            'provider' => $this->provider,
            'currency' => $this->currency,
            'amount' => $this->currency === 'KHR'
                ? (int) round((float) $this->amount)
                : number_format((float) $this->amount, 2, '.', ''),
            'exchange_rate_snapshot' => (float) $this->exchange_rate,
            'amount_usd_equivalent' => number_format((float) $this->amount_usd, 2, '.', ''),
            'provider_reference' => $this->transaction_ref,
            'khqr_payload' => $this->khqr_payload,
            'khqr_md5' => $this->khqr_md5,
            'status' => $this->status,
            'expires_at' => $this->expires_at?->utc()->toIso8601String(),
            'paid_at' => $this->paid_at?->utc()->toIso8601String(),
            'refunded_at' => $this->refunded_at?->utc()->toIso8601String(),
            'refund_reason' => $this->refund_reason,
            'ticket_code' => $this->whenLoaded('booking', fn () => $this->booking?->ticket?->ticket_code),
        ];
    }
}

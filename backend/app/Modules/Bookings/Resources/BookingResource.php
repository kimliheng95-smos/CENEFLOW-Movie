<?php

namespace App\Modules\Bookings\Resources;

use App\Modules\Payments\Resources\PaymentResource;
use App\Services\CurrencyConverter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $this->loadMissing(['user', 'bookingSeats', 'showtime.movie', 'showtime.theater', 'showtime.branch', 'payments', 'ticket']);
        $latestPayment = $this->payments->sortByDesc('id')->first();
        $converter = app(CurrencyConverter::class);

        return [
            'id' => $this->id,
            'booking_code' => $this->booking_code,
            'status' => $this->status,
            'seat_count' => $this->seat_count,
            'customer' => $this->user ? [
                'id' => $this->user->id,
                'full_name' => $this->user->full_name,
                'email' => $this->user->email,
                'phone' => $this->user->phone,
            ] : null,
            'pricing' => [
                'subtotal_usd' => number_format((float) $this->subtotal_usd, 2, '.', ''),
                'discount_usd' => number_format((float) $this->discount_usd, 2, '.', ''),
                'total_usd' => number_format((float) $this->total_usd, 2, '.', ''),
                'total_khr_estimate' => $converter->usdToKhr((float) $this->total_usd),
            ],
            'seats' => $this->bookingSeats->map(fn ($bs) => [
                'seat_id' => $bs->seat_id,
                'seat_code' => $bs->seat_code,
                'seat_type' => $bs->seat_type,
                'unit_price_usd' => number_format((float) $bs->price_usd, 2, '.', ''),
                'status' => $bs->status,
            ])->values()->all(),
            'showtime' => $this->showtime ? [
                'id' => $this->showtime->id,
                'starts_at_utc' => $this->showtime->starts_at?->utc()->toIso8601String(),
                'starts_at_local' => $this->showtime->starts_at?->copy()->timezone(config('cineflow.display_timezone', 'Asia/Phnom_Penh'))->toIso8601String(),
                'movie_title' => $this->showtime->movie?->title,
                'poster_url' => $this->showtime->movie?->poster_url,
                'theater_name' => $this->showtime->theater?->name,
                'screen_type' => $this->showtime->theater?->screen_type,
                'branch_name' => $this->showtime->branch?->name,
            ] : null,
            'payment' => $latestPayment ? new PaymentResource($latestPayment) : null,
            'ticket_code' => $this->ticket?->ticket_code,
            'expires_at' => $this->expires_at?->utc()->toIso8601String(),
            'confirmed_at' => $this->confirmed_at?->utc()->toIso8601String(),
            'created_at' => $this->created_at?->utc()->toIso8601String(),
        ];
    }
}

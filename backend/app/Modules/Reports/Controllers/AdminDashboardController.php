<?php

namespace App\Modules\Reports\Controllers;

use App\Exceptions\DomainException;
use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Models\Payment;
use App\Models\SeatHold;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\Ticket;
use App\Modules\Bookings\Resources\BookingResource;
use App\Modules\Bookings\Services\BookingService;
use App\Services\CurrencyConverter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminDashboardController extends Controller
{
    public function __construct(
        private readonly BookingService $bookingService,
        private readonly CurrencyConverter $currencyConverter,
    ) {}

    public function dashboard(Request $request): JsonResponse
    {
        $actor = $request->user();
        $branchId = $actor->isSuperAdmin()
            ? ($request->filled('cinema_branch_id') ? (int) $request->query('cinema_branch_id') : null)
            : $actor->branch_id;

        $confirmedBookings = Booking::query()
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->where('status', 'CONFIRMED');

        $grossUsd = round((float) (clone $confirmedBookings)->sum('total_usd'), 2);
        $ticketsSold = (int) (clone $confirmedBookings)->sum('seat_count');
        $confirmedCount = (clone $confirmedBookings)->count();
        $activeHoldsCount = SeatHold::query()
            ->where('status', 'ACTIVE')
            ->where('expires_at', '>', now('UTC'))
            ->when($branchId, fn ($q) => $q->whereHas('showtime', fn ($sq) => $sq->where('branch_id', $branchId)))
            ->count();

        $checkedInCount = Ticket::query()
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->where('status', 'USED')
            ->count();

        return ApiResponse::success([
            'branch_id' => $branchId,
            'confirmed_bookings_count' => $confirmedCount,
            'tickets_sold' => $ticketsSold,
            'tickets_checked_in' => $checkedInCount,
            'active_seat_holds' => $activeHoldsCount,
            'gross_revenue_usd' => number_format($grossUsd, 2, '.', ''),
            'gross_revenue_khr_estimate' => $this->currencyConverter->usdToKhr($grossUsd),
        ]);
    }

    public function bookings(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = Booking::query()
            ->with(['user:id,full_name,email,phone', 'bookingSeats', 'showtime.movie', 'showtime.theater', 'showtime.branch', 'payments', 'ticket'])
            ->orderByDesc('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        } elseif ($request->filled('cinema_branch_id')) {
            $query->where('branch_id', (int) $request->query('cinema_branch_id'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        if ($request->filled('search')) {
            $term = trim((string) $request->query('search'));
            $query->where(function ($sub) use ($term) {
                $sub->where('booking_code', 'like', "%{$term}%")
                    ->orWhereHas('user', function ($uq) use ($term) {
                        $uq->where('full_name', 'like', "%{$term}%")
                            ->orWhere('email', 'like', "%{$term}%");
                    });
            });
        }

        $paginator = $query->paginate(20);

        return ApiResponse::paginated($paginator, BookingResource::collection($paginator));
    }

    public function releaseHold(Request $request, string $bookingCode): JsonResponse
    {
        $booking = Booking::query()->where('booking_code', $bookingCode)->firstOrFail();
        $data = $request->validate([
            'reason' => ['required', 'string', 'min:3', 'max:255'],
        ]);

        $released = $this->bookingService->adminReleaseHold($request->user(), $booking, $data['reason']);

        return ApiResponse::success(new BookingResource($released), 'Pending booking hold released.');
    }

    public function salesReport(Request $request): JsonResponse
    {
        $actor = $request->user();
        $branchId = $actor->isSuperAdmin()
            ? ($request->filled('cinema_branch_id') ? (int) $request->query('cinema_branch_id') : null)
            : $actor->branch_id;

        if (! $actor->isSuperAdmin() && $branchId === null) {
            throw new DomainException('Branch scope required.', 'BRANCH_FORBIDDEN', 403);
        }

        $paidPayments = Payment::query()
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->where('status', 'PAID');

        $byCurrency = (clone $paidPayments)
            ->selectRaw('currency, COUNT(*) as tx_count, SUM(amount) as total_amount, SUM(amount_usd) as total_usd')
            ->groupBy('currency')
            ->get();

        $refundedCount = Payment::query()
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->where('status', 'REFUNDED')
            ->count();

        return ApiResponse::success([
            'branch_id' => $branchId,
            'total_paid_usd_equivalent' => number_format((float) $paidPayments->sum('amount_usd'), 2, '.', ''),
            'refunded_transactions_count' => $refundedCount,
            'breakdown_by_currency' => $byCurrency,
        ]);
    }

    public function occupancyReport(Request $request): JsonResponse
    {
        $actor = $request->user();
        $branchId = $actor->isSuperAdmin()
            ? ($request->filled('cinema_branch_id') ? (int) $request->query('cinema_branch_id') : null)
            : $actor->branch_id;

        $showtimes = Showtime::query()
            ->with(['movie:id,title', 'theater:id,name', 'branch:id,name'])
            ->when($branchId, fn ($q) => $q->where('branch_id', $branchId))
            ->orderByDesc('starts_at')
            ->limit(25)
            ->get();

        $rows = $showtimes->map(function (Showtime $showtime) {
            $counts = ShowtimeSeat::query()
                ->where('showtime_id', $showtime->id)
                ->selectRaw("COUNT(*) as total_seats, SUM(CASE WHEN status = 'BOOKED' THEN 1 ELSE 0 END) as booked_seats")
                ->first();

            $total = (int) ($counts->total_seats ?? 0);
            $booked = (int) ($counts->booked_seats ?? 0);

            return [
                'showtime_id' => $showtime->id,
                'movie_title' => $showtime->movie?->title,
                'branch_name' => $showtime->branch?->name,
                'theater_name' => $showtime->theater?->name,
                'starts_at_utc' => $showtime->starts_at?->utc()->toIso8601String(),
                'total_seats' => $total,
                'booked_seats' => $booked,
                'occupancy_percent' => $total > 0 ? round(($booked / $total) * 100, 1) : 0.0,
            ];
        });

        return ApiResponse::success($rows);
    }
}

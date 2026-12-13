<?php

namespace App\Modules\Showtimes\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Showtime;
use App\Modules\Showtimes\Requests\StoreShowtimeRequest;
use App\Modules\Showtimes\Requests\UpdateShowtimeRequest;
use App\Modules\Showtimes\Resources\ShowtimeResource;
use App\Modules\Showtimes\Services\ShowtimeService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ShowtimeController extends Controller
{
    public function __construct(private readonly ShowtimeService $showtimeService) {}

    public function index(Request $request): JsonResponse
    {
        $query = Showtime::query()
            ->with(['movie', 'theater', 'branch'])
            ->withCount(['showtimeSeats as available_seats_count' => fn ($q) => $q->where('status', 'AVAILABLE')])
            ->where('status', 'ON_SALE')
            ->where('starts_at', '>', now('UTC'))
            ->orderBy('starts_at');

        if ($request->filled('movie_id')) {
            $query->where('movie_id', (int) $request->query('movie_id'));
        }

        if ($request->filled('branch_id')) {
            $query->where('branch_id', (int) $request->query('branch_id'));
        }

        if ($request->filled('date')) {
            $tz = config('cineflow.display_timezone', 'Asia/Phnom_Penh');
            $startUtc = Carbon::parse($request->query('date'), $tz)->startOfDay()->utc();
            $endUtc = Carbon::parse($request->query('date'), $tz)->endOfDay()->utc();
            $query->whereBetween('starts_at', [$startUtc, $endUtc]);
        }

        $paginator = $query->paginate((int) $request->query('per_page', 30));

        return ApiResponse::paginated($paginator, ShowtimeResource::collection($paginator));
    }

    public function show(Showtime $showtime): JsonResponse
    {
        $showtime->load(['movie', 'theater', 'branch'])
            ->loadCount(['showtimeSeats as available_seats_count' => fn ($q) => $q->where('status', 'AVAILABLE')]);

        return ApiResponse::success(new ShowtimeResource($showtime));
    }

    public function store(StoreShowtimeRequest $request): JsonResponse
    {
        $showtime = $this->showtimeService->create($request->user(), $request->validated());

        return ApiResponse::created(new ShowtimeResource($showtime), 'Showtime scheduled successfully.');
    }

    public function update(UpdateShowtimeRequest $request, Showtime $showtime): JsonResponse
    {
        $updated = $this->showtimeService->update($request->user(), $showtime, $request->validated());

        return ApiResponse::success(new ShowtimeResource($updated), 'Showtime updated.');
    }
}

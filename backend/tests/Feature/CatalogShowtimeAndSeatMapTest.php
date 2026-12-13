<?php

namespace Tests\Feature;

use App\Models\CinemaBranch;
use App\Models\Genre;
use App\Models\Role;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SettingsAndCinemaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CatalogShowtimeAndSeatMapTest extends TestCase
{
    use RefreshDatabase;

    private CinemaBranch $aeonBranch;

    private CinemaBranch $tkBranch;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RolesAndPermissionsSeeder::class, SettingsAndCinemaSeeder::class]);
        $this->aeonBranch = CinemaBranch::query()->where('code', 'CF-PP-AEON1')->firstOrFail();
        $this->tkBranch = CinemaBranch::query()->where('code', 'CF-PP-TK')->firstOrFail();
    }

    private function createUserWithRole(string $roleSlug, ?int $branchId = null): User
    {
        $user = User::factory()->create(['branch_id' => $branchId]);
        $role = Role::query()->where('slug', $roleSlug)->firstOrFail();
        $user->roles()->attach($role->id, ['created_at' => now('UTC')]);

        return $user->load('roles.permissions');
    }

    public function test_full_theater_layout_showtime_overlap_and_seat_map_pricing_flow(): void
    {
        $superAdmin = $this->createUserWithRole('super_admin');
        $aeonAdmin = $this->createUserWithRole('cinema_admin', $this->aeonBranch->id);
        $tkAdmin = $this->createUserWithRole('cinema_admin', $this->tkBranch->id);

        // 1. Create Movie
        Sanctum::actingAs($superAdmin);
        $genreId = Genre::query()->where('slug', 'sci-fi')->value('id');
        $movieRes = $this->postJson('/api/v1/admin/movies', [
            'title' => 'Interstellar Odyssey',
            'duration_minutes' => 120,
            'age_rating' => 'PG-13',
            'status' => 'NOW_SHOWING',
            'genre_ids' => [$genreId],
        ])->assertStatus(201);
        $movieId = $movieRes->json('data.id');

        // 2. AEON Admin creates Theater + Seat Layout (STANDARD, VIP, COUPLE)
        Sanctum::actingAs($aeonAdmin);
        $theaterRes = $this->postJson('/api/v1/admin/theaters', [
            'name' => 'Hall 1 IMAX',
            'screen_type' => 'IMAX',
            'total_rows' => 3,
            'total_cols' => 2,
        ])->assertStatus(201);
        $theaterId = $theaterRes->json('data.id');

        // Out-of-bounds seat rejected cleanly
        $this->putJson("/api/v1/admin/theaters/{$theaterId}/seats/layout", [
            'seats' => [
                ['row_label' => 'Z', 'seat_number' => 1, 'seat_code' => 'Z1', 'row_index' => 9, 'col_index' => 0, 'seat_type' => 'STANDARD'],
            ],
        ])->assertStatus(422)->assertJsonPath('error_code', 'INVALID_SEAT_GRID');

        $this->putJson("/api/v1/admin/theaters/{$theaterId}/seats/layout", [
            'seats' => [
                ['row_label' => 'A', 'seat_number' => 1, 'seat_code' => 'A1', 'row_index' => 0, 'col_index' => 0, 'seat_type' => 'STANDARD'],
                ['row_label' => 'B', 'seat_number' => 1, 'seat_code' => 'B1', 'row_index' => 1, 'col_index' => 0, 'seat_type' => 'VIP'],
                ['row_label' => 'C', 'seat_number' => 1, 'seat_code' => 'C1', 'row_index' => 2, 'col_index' => 0, 'seat_type' => 'COUPLE'],
            ],
        ])->assertOk();

        // 3. Schedule Showtime -> Provisions showtime_seats with exact tier prices
        $startsAt = now('UTC')->addDays(1)->setTime(12, 0)->toIso8601String();
        $showtimeRes = $this->postJson('/api/v1/admin/showtimes', [
            'movie_id' => $movieId,
            'theater_id' => $theaterId,
            'starts_at' => $startsAt,
            'base_price_usd' => 10.00,
        ])->assertStatus(201);
        $showtimeId = $showtimeRes->json('data.id');

        // Overlap within 120min + 15min cleaning buffer rejected with 409
        $overlapStart = now('UTC')->addDays(1)->setTime(13, 30)->toIso8601String();
        $this->postJson('/api/v1/admin/showtimes', [
            'movie_id' => $movieId,
            'theater_id' => $theaterId,
            'starts_at' => $overlapStart,
            'base_price_usd' => 10.00,
        ])->assertStatus(409)->assertJsonPath('error_code', 'SHOWTIME_OVERLAP');

        // 4. Public discovery endpoints
        $this->getJson('/api/v1/movies?status=NOW_SHOWING&genre=sci-fi')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->getJson("/api/v1/movies/{$movieRes->json('data.slug')}")
            ->assertOk()
            ->assertJsonPath('data.title', 'Interstellar Odyssey');

        // Simulate expired hold on A1 to confirm seat map reports it AVAILABLE
        $a1ShowtimeSeat = ShowtimeSeat::query()
            ->where('showtime_id', $showtimeId)
            ->whereHas('seat', fn ($q) => $q->where('seat_code', 'A1'))
            ->firstOrFail();
        $a1ShowtimeSeat->update([
            'status' => 'HELD',
            'held_until' => now('UTC')->subMinutes(2),
        ]);

        // 5. Block seat C1 by AEON Admin
        $c1SeatId = ShowtimeSeat::query()
            ->where('showtime_id', $showtimeId)
            ->whereHas('seat', fn ($q) => $q->where('seat_code', 'C1'))
            ->value('seat_id');

        $this->postJson("/api/v1/admin/showtimes/{$showtimeId}/seats/block", [
            'seat_ids' => [$c1SeatId],
            'reason' => 'Maintenance',
        ])->assertOk()->assertJsonPath('data.blocked_count', 1);

        // TK Admin cannot block AEON seats
        Sanctum::actingAs($tkAdmin);
        $this->postJson("/api/v1/admin/showtimes/{$showtimeId}/seats/unblock", [
            'seat_ids' => [$c1SeatId],
        ])->assertStatus(403)->assertJsonPath('error_code', 'BRANCH_FORBIDDEN');

        // 6. Verify Seat Map Pricing (USD & KHR) & Statuses
        $seatMap = $this->getJson("/api/v1/showtimes/{$showtimeId}/seats")->assertOk();
        $seats = collect($seatMap->json('data.seats'));

        $this->assertSame('AVAILABLE', $seats->firstWhere('seat_code', 'A1')['status']);
        $this->assertSame('10.00', $seats->firstWhere('seat_code', 'A1')['price_usd']);
        $this->assertSame(41000, $seats->firstWhere('seat_code', 'A1')['price_khr']);

        $this->assertSame('13.50', $seats->firstWhere('seat_code', 'B1')['price_usd']);
        $this->assertSame('BLOCKED', $seats->firstWhere('seat_code', 'C1')['status']);
        $this->assertSame('20.00', $seats->firstWhere('seat_code', 'C1')['price_usd']);
    }
}

<?php

namespace Tests\Feature;

use App\Jobs\ReleaseExpiredSeatHoldsJob;
use App\Models\CinemaBranch;
use App\Models\Genre;
use App\Models\Movie;
use App\Models\Promotion;
use App\Models\Role;
use App\Models\Seat;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\Theater;
use App\Models\Ticket;
use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SettingsAndCinemaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BookingPaymentAndTicketLifecycleTest extends TestCase
{
    use RefreshDatabase;

    private CinemaBranch $aeonBranch;

    private CinemaBranch $tkBranch;

    private Showtime $showtime;

    private array $seatIds = [];

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RolesAndPermissionsSeeder::class, SettingsAndCinemaSeeder::class]);

        $this->aeonBranch = CinemaBranch::query()->where('code', 'CF-PP-AEON1')->firstOrFail();
        $this->tkBranch = CinemaBranch::query()->where('code', 'CF-PP-TK')->firstOrFail();

        $theater = Theater::query()->create([
            'branch_id' => $this->aeonBranch->id,
            'name' => 'Hall 1 IMAX',
            'screen_type' => 'IMAX',
            'total_rows' => 2,
            'total_cols' => 2,
            'is_active' => true,
        ]);

        $movie = Movie::query()->create([
            'slug' => 'test-imax-movie',
            'title' => 'Test IMAX Movie',
            'duration_minutes' => 120,
            'age_rating' => 'PG-13',
            'status' => 'NOW_SHOWING',
        ]);
        $movie->genres()->attach(Genre::query()->first()->id);

        $startsAt = now('UTC')->addMinutes(30);
        $this->showtime = Showtime::query()->create([
            'movie_id' => $movie->id,
            'theater_id' => $theater->id,
            'branch_id' => $this->aeonBranch->id,
            'starts_at' => $startsAt,
            'ends_at' => $startsAt->copy()->addMinutes(135),
            'base_price_usd' => 10.00,
            'status' => 'ON_SALE',
        ]);

        foreach (['A1', 'A2', 'B1', 'B2'] as $idx => $code) {
            $seat = Seat::query()->create([
                'theater_id' => $theater->id,
                'row_label' => substr($code, 0, 1),
                'seat_number' => (int) substr($code, 1),
                'seat_code' => $code,
                'row_index' => intdiv($idx, 2),
                'col_index' => $idx % 2,
                'seat_type' => $idx >= 2 ? 'VIP' : 'STANDARD',
                'price_multiplier' => $idx >= 2 ? 1.50 : 1.00,
                'extra_price_usd' => 0.00,
                'is_active' => true,
            ]);
            $this->seatIds[$code] = $seat->id;

            ShowtimeSeat::query()->create([
                'showtime_id' => $this->showtime->id,
                'seat_id' => $seat->id,
                'seat_type' => $seat->seat_type,
                'price_usd' => $idx >= 2 ? 15.00 : 10.00,
                'status' => 'AVAILABLE',
            ]);
        }

        Promotion::query()->create([
            'code' => 'SAVE10',
            'name' => '10% Off',
            'discount_type' => 'PERCENTAGE',
            'discount_value' => 10,
            'min_order_usd' => 5,
            'limit_per_user' => 1,
            'starts_at' => now('UTC')->subDay(),
            'ends_at' => now('UTC')->addDays(7),
            'is_active' => true,
        ]);
    }

    private function userWithRole(string $slug, ?int $branchId = null): User
    {
        $user = User::factory()->create(['branch_id' => $branchId]);
        $role = Role::query()->where('slug', $slug)->firstOrFail();
        $user->roles()->attach($role->id, ['created_at' => now('UTC')]);

        return $user->load('roles.permissions');
    }

    public function test_end_to_end_hold_checkout_khr_sandbox_payment_ticket_and_atomic_checkin(): void
    {
        $customerA = $this->userWithRole('customer');
        $customerB = $this->userWithRole('customer');
        $aeonStaff = $this->userWithRole('ticket_staff', $this->aeonBranch->id);
        $tkStaff = $this->userWithRole('ticket_staff', $this->tkBranch->id);

        // 1. Customer A holds A1 and B1 (10 + 15 = 25 USD)
        Sanctum::actingAs($customerA);
        $holdRes = $this->postJson('/api/v1/bookings/holds', [
            'showtime_id' => $this->showtime->id,
            'seat_ids' => [$this->seatIds['A1'], $this->seatIds['B1']],
        ])->assertStatus(201)
            ->assertJsonPath('data.subtotal_usd', '25.00');

        $holdUuid = $holdRes->json('data.hold_uuid');

        // 2. Customer B cannot hold B1 -> 409 SEAT_ALREADY_RESERVED
        Sanctum::actingAs($customerB);
        $this->postJson('/api/v1/bookings/holds', [
            'showtime_id' => $this->showtime->id,
            'seat_ids' => [$this->seatIds['B1']],
        ])->assertStatus(409)
            ->assertJsonPath('error_code', 'SEAT_ALREADY_RESERVED')
            ->assertJsonPath('errors.unavailable_seats.0', 'B1');

        // 3. Customer A checks out with promo SAVE10 in KHR + Idempotency-Key
        Sanctum::actingAs($customerA);
        $checkout1 = $this->withHeader('Idempotency-Key', 'idem-checkout-001')
            ->postJson('/api/v1/bookings', [
                'hold_uuid' => $holdUuid,
                'currency' => 'KHR',
                'promo_code' => 'SAVE10',
            ])->assertStatus(201);

        $bookingCode = $checkout1->json('data.booking.booking_code');
        $paymentUuid = $checkout1->json('data.payment.payment_uuid');

        $this->assertSame('22.50', $checkout1->json('data.booking.pricing.total_usd'));
        $this->assertSame(92300, $checkout1->json('data.payment.amount')); // 22.50 * 4100 = 92250 -> 92300

        // Duplicate checkout request with same Idempotency-Key returns same booking/payment
        $checkout2 = $this->withHeader('Idempotency-Key', 'idem-checkout-001')
            ->postJson('/api/v1/bookings', [
                'hold_uuid' => $holdUuid,
                'currency' => 'KHR',
                'promo_code' => 'SAVE10',
            ])->assertStatus(201);
        $this->assertSame($bookingCode, $checkout2->json('data.booking.booking_code'));
        $this->assertSame($paymentUuid, $checkout2->json('data.payment.payment_uuid'));

        // 4. Sandbox Payment Simulation -> PAID confirms booking, books seats, issues QR ticket
        $this->postJson("/api/v1/payments/{$paymentUuid}/sandbox-simulate", [
            'outcome' => 'PAID',
        ])->assertOk()
            ->assertJsonPath('data.status', 'PAID');

        $this->assertDatabaseHas('bookings', ['booking_code' => $bookingCode, 'status' => 'CONFIRMED']);
        $this->assertDatabaseHas('showtime_seats', ['showtime_id' => $this->showtime->id, 'seat_id' => $this->seatIds['A1'], 'status' => 'BOOKED']);
        $this->assertDatabaseHas('promotion_usages', ['user_id' => $customerA->id]);
        $this->assertDatabaseHas('notifications', ['user_id' => $customerA->id, 'type' => 'BOOKING_CONFIRMED']);

        // 5. Retrieve Ticket & QR payload
        $ticketsRes = $this->getJson('/api/v1/tickets')->assertOk();
        $ticketCode = $ticketsRes->json('data.0.ticket_code');
        $qrPayload = $ticketsRes->json('data.0.qr_payload');
        $this->assertStringStartsWith("CF1:{$ticketCode}:", $qrPayload);

        // 6. Wrong-branch Ticket Staff rejected (CT-09) and logged
        Sanctum::actingAs($tkStaff);
        $this->postJson('/api/v1/staff/tickets/validate', [
            'qr_payload' => $qrPayload,
        ])->assertStatus(403)->assertJsonPath('error_code', 'BRANCH_FORBIDDEN');
        $this->assertDatabaseHas('ticket_scans', ['result' => 'WRONG_BRANCH']);

        // 7. Correct AEON Ticket Staff validates QR once -> SUCCESS
        Sanctum::actingAs($aeonStaff);
        $this->postJson('/api/v1/staff/tickets/validate', [
            'qr_payload' => $qrPayload,
            'device_info' => 'Gate-1',
        ])->assertOk()
            ->assertJsonPath('data.status', 'USED')
            ->assertJsonPath('data.seats', 'A1, B1');

        // 8. Second scan of same QR fails -> 409 TICKET_ALREADY_USED (CT-08)
        $this->postJson('/api/v1/staff/tickets/validate', [
            'qr_payload' => $qrPayload,
            'device_info' => 'Gate-2',
        ])->assertStatus(409)->assertJsonPath('error_code', 'TICKET_ALREADY_USED');

        $this->assertDatabaseHas('ticket_scans', ['result' => 'SUCCESS']);
        $this->assertDatabaseHas('ticket_scans', ['result' => 'ALREADY_USED']);
    }

    public function test_signed_webhook_confirmation_and_duplicate_deduplication_and_cashier_refund(): void
    {
        $customer = $this->userWithRole('customer');
        $cashier = $this->userWithRole('cashier', $this->aeonBranch->id);
        $superAdmin = $this->userWithRole('super_admin');

        Sanctum::actingAs($customer);
        $holdRes = $this->postJson('/api/v1/bookings/holds', [
            'showtime_id' => $this->showtime->id,
            'seat_ids' => [$this->seatIds['A2']],
        ])->assertStatus(201);

        $checkout = $this->withHeader('Idempotency-Key', 'idem-wh-001')
            ->postJson('/api/v1/bookings', [
                'hold_uuid' => $holdRes->json('data.hold_uuid'),
                'currency' => 'USD',
            ])->assertStatus(201);

        $paymentUuid = $checkout->json('data.payment.payment_uuid');
        $providerRef = $checkout->json('data.payment.provider_reference');

        $payload = [
            'event_id' => 'evt_bakong_999',
            'provider_reference' => $providerRef,
            'status' => 'PAID',
            'amount' => 10.00,
            'currency' => 'USD',
        ];
        $raw = json_encode($payload);
        $secret = config('cineflow.payment.bakong_webhook_secret');
        $validSig = hash_hmac('sha256', $raw, $secret);

        // Invalid signature rejected
        $this->call('POST', '/api/v1/webhooks/payments/sandbox', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_X_CINEFLOW_SIGNATURE' => 'invalid-signature',
        ], $raw)->assertStatus(401)->assertJsonPath('error_code', 'INVALID_WEBHOOK_SIGNATURE');

        // First valid webhook confirms booking & issues 1 ticket
        $this->call('POST', '/api/v1/webhooks/payments/sandbox', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_X_CINEFLOW_SIGNATURE' => $validSig,
        ], $raw)->assertOk()->assertJsonPath('data.already_processed', false);

        // Exact duplicate webhook ignored safely (CT-04)
        $this->call('POST', '/api/v1/webhooks/payments/sandbox', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_X_CINEFLOW_SIGNATURE' => $validSig,
        ], $raw)->assertOk()->assertJsonPath('data.already_processed', true);

        $this->assertSame(1, Ticket::query()->count());

        // Cashier refunds confirmed payment -> voids ticket, releases future seat, writes audit log
        Sanctum::actingAs($cashier);
        $this->postJson("/api/v1/admin/payments/{$paymentUuid}/refund", [
            'reason' => 'Customer requested cancellation before showtime',
        ])->assertOk()->assertJsonPath('data.status', 'REFUNDED');

        $this->assertDatabaseHas('tickets', ['status' => 'VOID']);
        $this->assertDatabaseHas('showtime_seats', ['showtime_id' => $this->showtime->id, 'seat_id' => $this->seatIds['A2'], 'status' => 'AVAILABLE']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'payment.refunded']);

        // Dashboard & Reports reflect clean state, and Admin Bookings/Payments expose customer details
        Sanctum::actingAs($superAdmin);
        $this->getJson('/api/v1/admin/reports/sales')->assertOk();
        $this->getJson('/api/v1/admin/reports/occupancy')->assertOk();
        $this->getJson('/api/v1/admin/bookings?search=' . urlencode($customer->full_name))
            ->assertOk()
            ->assertJsonPath('data.0.customer.full_name', $customer->full_name)
            ->assertJsonPath('data.0.customer.email', $customer->email);
        $this->getJson('/api/v1/admin/payments')
            ->assertOk()
            ->assertJsonPath('data.0.customer.full_name', $customer->full_name);
    }

    public function test_expired_hold_job_releases_seats_and_rejects_late_checkout_and_started_showtime(): void
    {
        $customer = $this->userWithRole('customer');
        Sanctum::actingAs($customer);

        $holdRes = $this->postJson('/api/v1/bookings/holds', [
            'showtime_id' => $this->showtime->id,
            'seat_ids' => [$this->seatIds['B2']],
        ])->assertStatus(201);

        $holdUuid = $holdRes->json('data.hold_uuid');

        // Travel 6 minutes forward so 5-minute hold expires
        $this->travel(6)->minutes();

        $released = app(ReleaseExpiredSeatHoldsJob::class)->handle();
        $this->assertSame(1, $released);
        $this->assertDatabaseHas('showtime_seats', [
            'showtime_id' => $this->showtime->id,
            'seat_id' => $this->seatIds['B2'],
            'status' => 'AVAILABLE',
        ]);

        // Checkout with expired hold returns 410 HOLD_EXPIRED (CT-06)
        $this->postJson('/api/v1/bookings', [
            'hold_uuid' => $holdUuid,
            'currency' => 'USD',
        ])->assertStatus(410)->assertJsonPath('error_code', 'HOLD_EXPIRED');

        // Travel past showtime start -> holding seats rejected (BR-05)
        $this->travel(40)->minutes();
        $this->postJson('/api/v1/bookings/holds', [
            'showtime_id' => $this->showtime->id,
            'seat_ids' => [$this->seatIds['B2']],
        ])->assertStatus(422)->assertJsonPath('error_code', 'SHOWTIME_STARTED');
    }
}

<?php

namespace Tests\Feature;

use App\Models\CinemaBranch;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SettingsAndCinemaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RbacAndBranchIsolationTest extends TestCase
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

    public function test_customer_cannot_access_admin_endpoints(): void
    {
        $customer = $this->createUserWithRole('customer');
        Sanctum::actingAs($customer);

        $this->getJson('/api/v1/admin/theaters')->assertStatus(403)->assertJsonPath('error_code', 'FORBIDDEN');
        $this->getJson('/api/v1/admin/settings')->assertStatus(403)->assertJsonPath('error_code', 'FORBIDDEN');
    }

    public function test_cinema_admin_can_create_branch_staff_and_is_blocked_from_privilege_escalation_or_cross_branch(): void
    {
        $aeonAdmin = $this->createUserWithRole('cinema_admin', $this->aeonBranch->id);
        Sanctum::actingAs($aeonAdmin);

        // Allowed: create ticket_staff in own branch
        $this->postJson('/api/v1/admin/staff', [
            'full_name' => 'Gate Staff 1',
            'email' => 'gate1@cineflow.local',
            'password' => 'Pass12345!',
            'role_slug' => 'ticket_staff',
        ])->assertStatus(201)
            ->assertJsonPath('data.cinema_branch_id', $this->aeonBranch->id)
            ->assertJsonPath('data.roles.0', 'ticket_staff');

        $this->assertDatabaseHas('audit_logs', ['action' => 'staff.created']);

        // Blocked: privilege escalation to super_admin
        $this->postJson('/api/v1/admin/staff', [
            'full_name' => 'Rogue Super Admin',
            'email' => 'rogue@cineflow.local',
            'password' => 'Pass12345!',
            'role_slug' => 'super_admin',
        ])->assertStatus(403)->assertJsonPath('error_code', 'FORBIDDEN');

        // Blocked: creating staff in TK branch (CT-09 branch isolation)
        $this->postJson('/api/v1/admin/staff', [
            'full_name' => 'Other Branch Staff',
            'email' => 'tkstaff@cineflow.local',
            'password' => 'Pass12345!',
            'role_slug' => 'ticket_staff',
            'cinema_branch_id' => $this->tkBranch->id,
        ])->assertStatus(403)->assertJsonPath('error_code', 'BRANCH_FORBIDDEN');

        // Blocked: updating TK branch details
        $this->patchJson("/api/v1/admin/branches/{$this->tkBranch->id}", [
            'name' => 'Hijacked Branch',
        ])->assertStatus(403)->assertJsonPath('error_code', 'BRANCH_FORBIDDEN');
    }

    public function test_movie_manager_can_manage_movies_only(): void
    {
        $manager = $this->createUserWithRole('movie_manager');
        Sanctum::actingAs($manager);

        $this->postJson('/api/v1/admin/movies', [
            'title' => 'Dune: Part Three',
            'duration_minutes' => 155,
            'age_rating' => 'PG-13',
            'status' => 'NOW_SHOWING',
        ])->assertStatus(201)->assertJsonPath('data.slug', 'dune-part-three');

        $this->postJson('/api/v1/admin/branches', [
            'code' => 'CF-SR-01',
            'name' => 'Siem Reap Branch',
            'city' => 'Siem Reap',
            'address' => 'Pub Street',
        ])->assertStatus(403);
    }
}

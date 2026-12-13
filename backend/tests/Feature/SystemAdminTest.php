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

class SystemAdminTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RolesAndPermissionsSeeder::class, SettingsAndCinemaSeeder::class]);
    }

    private function createUserWithRole(string $roleSlug, ?int $branchId = null): User
    {
        $user = User::factory()->create(['branch_id' => $branchId]);
        $role = Role::query()->where('slug', $roleSlug)->firstOrFail();
        $user->roles()->attach($role->id, ['created_at' => now('UTC')]);

        return $user->load('roles.permissions');
    }

    public function test_super_admin_can_create_promotions_and_update_settings_with_audit_logs(): void
    {
        $superAdmin = $this->createUserWithRole('super_admin');
        Sanctum::actingAs($superAdmin);

        $this->postJson('/api/v1/admin/promotions', [
            'code' => 'opening10',
            'name' => 'Grand Opening 10% Off',
            'discount_type' => 'PERCENTAGE',
            'discount_value' => 10,
            'starts_at' => now('UTC')->subDay()->toIso8601String(),
            'ends_at' => now('UTC')->addDays(10)->toIso8601String(),
        ])->assertStatus(201)->assertJsonPath('data.code', 'OPENING10');

        $this->patchJson('/api/v1/admin/settings', [
            'settings' => [
                ['key' => 'usd_to_khr_rate', 'value' => '4050'],
            ],
        ])->assertOk();

        $this->assertDatabaseHas('settings', ['key' => 'usd_to_khr_rate', 'value' => '4050']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'setting.updated']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'promotion.created']);

        // Branch admin cannot access global settings
        $aeonBranchId = CinemaBranch::query()->where('code', 'CF-PP-AEON1')->value('id');
        $cinemaAdmin = $this->createUserWithRole('cinema_admin', $aeonBranchId);
        Sanctum::actingAs($cinemaAdmin);

        $this->patchJson('/api/v1/admin/settings', [
            'settings' => [['key' => 'usd_to_khr_rate', 'value' => '4200']],
        ])->assertStatus(403);
    }
}

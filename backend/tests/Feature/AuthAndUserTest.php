<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SettingsAndCinemaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\TestCase;

class AuthAndUserTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RolesAndPermissionsSeeder::class, SettingsAndCinemaSeeder::class]);
    }

    public function test_customer_can_register_fetch_profile_and_logout(): void
    {
        $register = $this->postJson('/api/v1/auth/register', [
            'full_name' => 'Dara Sok',
            'email' => 'dara@example.com',
            'phone' => '+85512345678',
            'password' => 'SecretPass123!',
            'password_confirmation' => 'SecretPass123!',
            'preferred_language' => 'km',
        ]);

        $register->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'dara@example.com')
            ->assertJsonPath('data.user.roles.0', 'customer')
            ->assertJsonStructure(['data' => ['token', 'token_type', 'expires_at', 'user']]);

        $token = $register->json('data.token');

        $this->withToken($token)
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('data.full_name', 'Dara Sok');

        $this->withToken($token)
            ->patchJson('/api/v1/users/profile', [
                'full_name' => 'Dara Sok Updated',
                'preferred_language' => 'en',
            ])
            ->assertOk()
            ->assertJsonPath('data.full_name', 'Dara Sok Updated');

        $this->withToken($token)
            ->postJson('/api/v1/users/devices', [
                'platform' => 'ANDROID',
                'fcm_token' => 'fcm-token-abc-123',
                'device_name' => 'Pixel 9',
            ])
            ->assertStatus(201);

        $this->assertDatabaseHas('device_tokens', [
            'platform' => 'ANDROID',
            'device_name' => 'Pixel 9',
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/auth/logout')
            ->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_login_rejects_invalid_credentials_and_suspended_users(): void
    {
        $user = User::query()->create([
            'uuid' => (string) Str::uuid(),
            'full_name' => 'Suspended User',
            'email' => 'suspended@example.com',
            'password' => 'Password123!',
            'status' => 'SUSPENDED',
        ]);

        $roleId = DB::table('roles')->where('slug', 'customer')->value('id');
        DB::table('role_user')->insert(['user_id' => $user->id, 'role_id' => $roleId, 'created_at' => now('UTC')]);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'suspended@example.com',
            'password' => 'WrongPassword!',
        ])->assertStatus(401)->assertJsonPath('error_code', 'INVALID_CREDENTIALS');

        $this->postJson('/api/v1/auth/login', [
            'email' => 'suspended@example.com',
            'password' => 'Password123!',
        ])->assertStatus(403)->assertJsonPath('error_code', 'ACCOUNT_SUSPENDED');
    }

    public function test_user_can_update_password_with_correct_current_password(): void
    {
        $user = User::factory()->create(['password' => 'OldPass123!']);
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->patchJson('/api/v1/users/password', [
                'current_password' => 'WrongOldPass!',
                'password' => 'NewPass123!',
                'password_confirmation' => 'NewPass123!',
            ])
            ->assertStatus(422)
            ->assertJsonPath('error_code', 'INVALID_PASSWORD');

        $this->withToken($token)
            ->patchJson('/api/v1/users/password', [
                'current_password' => 'OldPass123!',
                'password' => 'NewPass123!',
                'password_confirmation' => 'NewPass123!',
            ])
            ->assertOk();
    }
}

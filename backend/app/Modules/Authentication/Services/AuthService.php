<?php

namespace App\Modules\Authentication\Services;

use App\Exceptions\DomainException;
use App\Models\Role;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class AuthService
{
    public function register(array $data): array
    {
        $user = DB::transaction(function () use ($data) {
            $user = User::query()->create([
                'uuid' => (string) Str::uuid(),
                'full_name' => $data['full_name'],
                'email' => strtolower($data['email']),
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'language' => $data['preferred_language'] ?? 'en',
                'status' => 'ACTIVE',
                'last_login_at' => now('UTC'),
            ]);

            $customerRole = Role::query()->where('slug', 'customer')->firstOrFail();
            $user->roles()->attach($customerRole->id, ['created_at' => now('UTC')]);

            return $user;
        });

        $user->load('roles.permissions', 'branch');
        $expiresAt = now('UTC')->addDays((int) config('cineflow.auth.customer_token_ttl_days', 30));
        $token = $user->createToken($data['device_name'] ?? 'mobile-app', ['*'], $expiresAt)->plainTextToken;

        return [
            'user' => $user,
            'token' => $token,
            'token_type' => 'Bearer',
            'expires_at' => $expiresAt->toIso8601String(),
        ];
    }

    public function login(array $data): array
    {
        $user = User::query()
            ->with('roles.permissions', 'branch')
            ->where('email', strtolower($data['email']))
            ->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw new DomainException('Invalid email or password.', 'INVALID_CREDENTIALS', 401);
        }

        if ($user->status !== 'ACTIVE') {
            throw new DomainException('Your account has been suspended. Contact support.', 'ACCOUNT_SUSPENDED', 403);
        }

        $user->forceFill(['last_login_at' => now('UTC')])->save();

        $isStaff = $user->roles->contains(fn (Role $r) => $r->slug !== 'customer');
        $expiresAt = $isStaff
            ? now('UTC')->addHours((int) config('cineflow.auth.staff_token_ttl_hours', 12))
            : now('UTC')->addDays((int) config('cineflow.auth.customer_token_ttl_days', 30));

        $token = $user->createToken($data['device_name'] ?? 'api-client', ['*'], $expiresAt)->plainTextToken;

        return [
            'user' => $user,
            'token' => $token,
            'token_type' => 'Bearer',
            'expires_at' => $expiresAt->toIso8601String(),
        ];
    }
}

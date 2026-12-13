<?php

namespace App\Modules\Users\Services;

use App\Exceptions\DomainException;
use App\Models\DeviceToken;
use App\Models\User;
use Illuminate\Support\Facades\Hash;

class UserService
{
    public function updateProfile(User $user, array $data): User
    {
        if (array_key_exists('preferred_language', $data)) {
            $data['language'] = $data['preferred_language'];
            unset($data['preferred_language']);
        }

        $user->fill($data);
        $user->save();

        return $user->fresh()->load('roles.permissions', 'branch');
    }

    public function updatePassword(User $user, string $currentPassword, string $newPassword): void
    {
        if (! Hash::check($currentPassword, $user->password)) {
            throw new DomainException('Current password is incorrect.', 'INVALID_PASSWORD', 422);
        }

        $user->forceFill(['password' => $newPassword])->save();
    }

    public function registerDevice(User $user, array $data): DeviceToken
    {
        $tokenHash = hash('sha256', $data['fcm_token']);

        return DeviceToken::query()->updateOrCreate(
            ['token_hash' => $tokenHash],
            [
                'user_id' => $user->id,
                'platform' => $data['platform'],
                'fcm_token' => $data['fcm_token'],
                'device_name' => $data['device_name'] ?? null,
                'is_active' => true,
                'last_seen_at' => now('UTC'),
            ]
        );
    }

    public function unregisterDevice(User $user, string $fcmToken): void
    {
        DeviceToken::query()
            ->where('user_id', $user->id)
            ->where('token_hash', hash('sha256', $fcmToken))
            ->delete();
    }
}

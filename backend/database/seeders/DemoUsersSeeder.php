<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class DemoUsersSeeder extends Seeder
{
    public function run(): void
    {
        $aeonBranchId = DB::table('cinema_branches')->where('code', 'CF-PP-AEON1')->value('id');
        $tkBranchId = DB::table('cinema_branches')->where('code', 'CF-PP-TK')->value('id');
        $roles = DB::table('roles')->pluck('id', 'slug');

        $accounts = [
            [
                'email' => 'superadmin@cineflow.local',
                'full_name' => 'CINEFLOW Super Admin',
                'phone' => '+85512000001',
                'cinema_branch_id' => null,
                'role' => 'super_admin',
            ],
            [
                'email' => 'admin.aeon@cineflow.local',
                'full_name' => 'AEON Branch Admin',
                'phone' => '+85512000002',
                'cinema_branch_id' => $aeonBranchId,
                'role' => 'cinema_admin',
            ],
            [
                'email' => 'admin.tk@cineflow.local',
                'full_name' => 'TK Branch Admin',
                'phone' => '+85512000003',
                'cinema_branch_id' => $tkBranchId,
                'role' => 'cinema_admin',
            ],
            [
                'email' => 'movies@cineflow.local',
                'full_name' => 'Movie Catalog Manager',
                'phone' => '+85512000004',
                'cinema_branch_id' => null,
                'role' => 'movie_manager',
            ],
            [
                'email' => 'cashier.aeon@cineflow.local',
                'full_name' => 'AEON Cashier',
                'phone' => '+85512000005',
                'cinema_branch_id' => $aeonBranchId,
                'role' => 'cashier',
            ],
            [
                'email' => 'staff.aeon@cineflow.local',
                'full_name' => 'AEON Ticket Staff',
                'phone' => '+85512000006',
                'cinema_branch_id' => $aeonBranchId,
                'role' => 'ticket_staff',
            ],
            [
                'email' => 'customer@cineflow.local',
                'full_name' => 'Sokha Chan',
                'phone' => '+85512000099',
                'cinema_branch_id' => null,
                'role' => 'customer',
            ],
        ];

        foreach ($accounts as $account) {
            $user = User::query()->firstOrCreate(
                ['email' => $account['email']],
                [
                    'uuid' => (string) Str::uuid(),
                    'branch_id' => $account['cinema_branch_id'],
                    'full_name' => $account['full_name'],
                    'phone' => $account['phone'],
                    'password' => Hash::make('Cineflow@2026!'),
                    'language' => 'en',
                    'status' => 'ACTIVE',
                    'email_verified_at' => now('UTC'),
                ]
            );

            $roleId = $roles[$account['role']] ?? null;
            if ($roleId) {
                DB::table('role_user')->updateOrInsert(
                    ['user_id' => $user->id, 'role_id' => $roleId],
                    ['created_at' => now('UTC')]
                );
            }
        }
    }
}

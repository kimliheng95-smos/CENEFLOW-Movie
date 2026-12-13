<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class RolesAndPermissionsSeeder extends Seeder
{
    public function run(): void
    {
        $now = now('UTC');

        $roles = [
            ['slug' => 'customer', 'name' => 'Customer', 'description' => 'Browse movies, hold/book seats, pay via KHQR, view QR tickets', 'is_branch_only' => false],
            ['slug' => 'super_admin', 'name' => 'Super Admin', 'description' => 'Full system administration across all cinema branches', 'is_branch_only' => false],
            ['slug' => 'cinema_admin', 'name' => 'Cinema Admin', 'description' => 'Manage assigned cinema branch, theaters, showtimes, staff, and reports', 'is_branch_only' => true],
            ['slug' => 'movie_manager', 'name' => 'Movie Manager', 'description' => 'Manage global movie catalog, genres, trailers, and release statuses', 'is_branch_only' => false],
            ['slug' => 'booking_manager', 'name' => 'Booking Manager', 'description' => 'Monitor and manage customer bookings and seat holds', 'is_branch_only' => true],
            ['slug' => 'cashier', 'name' => 'Cashier', 'description' => 'Review payment transactions, verify reconciliations, process refunds', 'is_branch_only' => true],
            ['slug' => 'ticket_staff', 'name' => 'Ticket Staff', 'description' => 'Scan and validate customer QR tickets at cinema check-in', 'is_branch_only' => true],
        ];

        foreach ($roles as $role) {
            DB::table('roles')->updateOrInsert(
                ['slug' => $role['slug']],
                array_merge($role, ['created_at' => $now, 'updated_at' => $now])
            );
        }

        $permissions = [
            ['slug' => 'movies.view', 'module' => 'Movies', 'description' => 'View movies and genres'],
            ['slug' => 'movies.manage', 'module' => 'Movies', 'description' => 'Create, edit, and archive movies and genres'],
            ['slug' => 'branches.view', 'module' => 'Cinemas', 'description' => 'View cinema branches'],
            ['slug' => 'branches.manage', 'module' => 'Cinemas', 'description' => 'Create and manage cinema branches'],
            ['slug' => 'theaters.manage', 'module' => 'Theaters', 'description' => 'Manage theaters and seat layout grids'],
            ['slug' => 'seats.block', 'module' => 'Seats', 'description' => 'Block or unblock seats for showtimes'],
            ['slug' => 'showtimes.view', 'module' => 'Showtimes', 'description' => 'View movie showtimes and seat availability'],
            ['slug' => 'showtimes.manage', 'module' => 'Showtimes', 'description' => 'Create, update, and cancel showtimes'],
            ['slug' => 'bookings.create', 'module' => 'Bookings', 'description' => 'Hold seats and create customer bookings'],
            ['slug' => 'bookings.view_own', 'module' => 'Bookings', 'description' => 'View own bookings and seat holds'],
            ['slug' => 'bookings.manage', 'module' => 'Bookings', 'description' => 'View and manage customer bookings'],
            ['slug' => 'payments.initiate', 'module' => 'Payments', 'description' => 'Initiate payment charges for own bookings'],
            ['slug' => 'payments.view', 'module' => 'Payments', 'description' => 'View payment records and webhooks'],
            ['slug' => 'payments.reconcile', 'module' => 'Payments', 'description' => 'Verify or reconcile pending payments'],
            ['slug' => 'payments.refund', 'module' => 'Payments', 'description' => 'Refund confirmed payments with mandatory audit log'],
            ['slug' => 'tickets.view_own', 'module' => 'Tickets', 'description' => 'View own issued QR tickets'],
            ['slug' => 'tickets.validate', 'module' => 'Tickets', 'description' => 'Scan and validate QR tickets at branch check-in'],
            ['slug' => 'promotions.manage', 'module' => 'Promotions', 'description' => 'Create and manage promotional discount codes'],
            ['slug' => 'staff.manage', 'module' => 'Users', 'description' => 'Create and manage staff accounts and role assignments'],
            ['slug' => 'reports.view', 'module' => 'Reports', 'description' => 'View sales, occupancy, and revenue reports'],
            ['slug' => 'audit_logs.view', 'module' => 'System', 'description' => 'View security and financial audit logs'],
            ['slug' => 'settings.manage', 'module' => 'System', 'description' => 'Modify global system settings'],
        ];

        foreach ($permissions as $permission) {
            DB::table('permissions')->updateOrInsert(
                ['slug' => $permission['slug']],
                array_merge($permission, ['created_at' => $now, 'updated_at' => $now])
            );
        }

        $roleIds = DB::table('roles')->pluck('id', 'slug');
        $permIds = DB::table('permissions')->pluck('id', 'slug');

        $matrix = [
            'super_admin' => array_keys($permIds->toArray()),
            'customer' => [
                'movies.view', 'branches.view', 'showtimes.view',
                'bookings.create', 'bookings.view_own', 'payments.initiate', 'tickets.view_own',
            ],
            'cinema_admin' => [
                'movies.view', 'branches.view', 'branches.manage', 'theaters.manage',
                'seats.block', 'showtimes.view', 'showtimes.manage', 'bookings.manage',
                'payments.view', 'payments.reconcile', 'payments.refund', 'tickets.validate',
                'promotions.manage', 'staff.manage', 'reports.view', 'audit_logs.view',
            ],
            'movie_manager' => [
                'movies.view', 'movies.manage', 'branches.view', 'showtimes.view',
            ],
            'booking_manager' => [
                'movies.view', 'branches.view', 'seats.block', 'showtimes.view',
                'bookings.manage', 'payments.view', 'reports.view',
            ],
            'cashier' => [
                'movies.view', 'branches.view', 'showtimes.view',
                'payments.view', 'payments.reconcile', 'payments.refund', 'reports.view',
            ],
            'ticket_staff' => [
                'movies.view', 'branches.view', 'showtimes.view', 'tickets.validate',
            ],
        ];

        foreach ($matrix as $roleSlug => $allowedPermissions) {
            $roleId = $roleIds[$roleSlug] ?? null;
            if (! $roleId) {
                continue;
            }
            foreach ($allowedPermissions as $permSlug) {
                $permId = $permIds[$permSlug] ?? null;
                if (! $permId) {
                    continue;
                }
                DB::table('permission_role')->updateOrInsert([
                    'role_id' => $roleId,
                    'permission_id' => $permId,
                ], []);
            }
        }
    }
}

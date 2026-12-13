<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class SettingsAndCinemaSeeder extends Seeder
{
    public function run(): void
    {
        $now = now('UTC');

        $settings = [
            ['key' => 'seat_hold_ttl_seconds', 'value' => '300', 'type' => 'INT', 'description' => 'Temporary seat hold duration in seconds (default 5 minutes)'],
            ['key' => 'max_seats_per_booking', 'value' => '8', 'type' => 'INT', 'description' => 'Maximum seats per booking'],
            ['key' => 'usd_to_khr_rate', 'value' => '4100', 'type' => 'DECIMAL', 'description' => 'Conversion rate from 1 USD to KHR'],
            ['key' => 'khr_rounding_unit', 'value' => '100', 'type' => 'INT', 'description' => 'Round KHR totals to nearest multiple'],
            ['key' => 'checkin_open_minutes_before', 'value' => '60', 'type' => 'INT', 'description' => 'Minutes before showtime start when QR check-in opens'],
            ['key' => 'booking_cutoff_minutes', 'value' => '0', 'type' => 'INT', 'description' => 'Minutes before showtime start when booking closes'],
            ['key' => 'display_timezone', 'value' => 'Asia/Phnom_Penh', 'type' => 'STRING', 'description' => 'Client presentation timezone'],
        ];

        foreach ($settings as $setting) {
            DB::table('settings')->updateOrInsert(
                ['key' => $setting['key']],
                array_merge($setting, ['created_at' => $now, 'updated_at' => $now])
            );
        }

        DB::table('cinemas')->updateOrInsert(
            ['code' => 'CINEFLOW'],
            [
                'name' => 'CINEFLOW Cinema',
                'tagline' => 'Next-Generation Cinema Experience',
                'support_email' => 'support@cineflow.example.com',
                'support_phone' => '+855 23 000 000',
                'is_active' => true,
                'created_at' => $now,
                'updated_at' => $now,
            ]
        );

        $cinemaId = DB::table('cinemas')->where('code', 'CINEFLOW')->value('id');

        $branches = [
            [
                'cinema_id' => $cinemaId,
                'code' => 'CF-PP-AEON1',
                'name' => 'CINEFLOW AEON Mall Phnom Penh',
                'city' => 'Phnom Penh',
                'address' => '3rd Floor, AEON Mall, Samdach Sothearos Blvd, Phnom Penh',
                'phone' => '+855 23 900 101',
                'latitude' => 11.5479100,
                'longitude' => 104.9334900,
                'timezone' => 'Asia/Phnom_Penh',
                'is_active' => true,
            ],
            [
                'cinema_id' => $cinemaId,
                'code' => 'CF-PP-TK',
                'name' => 'CINEFLOW TK Avenue',
                'city' => 'Phnom Penh',
                'address' => '2nd Floor, TK Avenue, St. 315, Toul Kork, Phnom Penh',
                'phone' => '+855 23 900 102',
                'latitude' => 11.5844200,
                'longitude' => 104.8994100,
                'timezone' => 'Asia/Phnom_Penh',
                'is_active' => true,
            ],
            [
                'cinema_id' => $cinemaId,
                'code' => 'CF-PP-OLYMPIA',
                'name' => 'CINEFLOW Olympia',
                'city' => 'Phnom Penh',
                'address' => '6th Floor, The Olympia Mall, Oknha Tep Phan St, Phnom Penh',
                'phone' => '+855 23 900 103',
                'latitude' => 11.5586000,
                'longitude' => 104.9114000,
                'timezone' => 'Asia/Phnom_Penh',
                'is_active' => true,
            ],
            [
                'cinema_id' => $cinemaId,
                'code' => 'CF-PP-271',
                'name' => 'CINEFLOW 271 Mega Mall',
                'city' => 'Phnom Penh',
                'address' => '3rd Floor, Chip Mong 271 Mega Mall, St. 271, Phnom Penh',
                'phone' => '+855 23 900 104',
                'latitude' => 11.5295000,
                'longitude' => 104.9182000,
                'timezone' => 'Asia/Phnom_Penh',
                'is_active' => true,
            ],
        ];

        foreach ($branches as $branch) {
            DB::table('cinema_branches')->updateOrInsert(
                ['code' => $branch['code']],
                array_merge($branch, ['created_at' => $now, 'updated_at' => $now])
            );
        }

        $genres = [
            ['slug' => 'action', 'name' => 'Action', 'name_km' => 'សកម្មភាព'],
            ['slug' => 'sci-fi', 'name' => 'Sci-Fi', 'name_km' => 'វិទ្យាសាស្ត្រប្រឌិត'],
            ['slug' => 'animation', 'name' => 'Animation', 'name_km' => 'គំនូរជីវចល'],
            ['slug' => 'horror', 'name' => 'Horror', 'name_km' => 'រន្ធត់'],
            ['slug' => 'comedy', 'name' => 'Comedy', 'name_km' => 'កំប្លែង'],
            ['slug' => 'drama', 'name' => 'Drama', 'name_km' => 'មនោសញ្ចេតនា'],
            ['slug' => 'thriller', 'name' => 'Thriller', 'name_km' => 'រន្ធត់ចិត្ត'],
            ['slug' => 'adventure', 'name' => 'Adventure', 'name_km' => 'ផ្សងព្រេង'],
        ];

        foreach ($genres as $genre) {
            DB::table('genres')->updateOrInsert(
                ['slug' => $genre['slug']],
                array_merge($genre, ['created_at' => $now, 'updated_at' => $now])
            );
        }
    }
}

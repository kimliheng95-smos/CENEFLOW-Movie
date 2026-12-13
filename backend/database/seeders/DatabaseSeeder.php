<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            RolesAndPermissionsSeeder::class,
            SettingsAndCinemaSeeder::class,
        ]);

        if (app()->environment(['local', 'development'])) {
            $this->call([
                DemoUsersSeeder::class,
                DemoCatalogSeeder::class,
            ]);
        } elseif (app()->environment('testing')) {
            $this->call([
                DemoUsersSeeder::class,
            ]);
        }
    }
}

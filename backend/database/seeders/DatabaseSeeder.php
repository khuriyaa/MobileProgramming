<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call(PmbCatalogSeeder::class);

        $adminEmail = env('PMB_ADMIN_EMAIL');
        $adminPassword = env('PMB_ADMIN_PASSWORD');

        if ($adminEmail && $adminPassword) {
            User::updateOrCreate(
                ['email' => $adminEmail],
                [
                    'name' => env('PMB_ADMIN_NAME', 'PMB Administrator'),
                    'password' => Hash::make($adminPassword),
                    'role' => 'admin',
                ],
            );
        }
    }
}

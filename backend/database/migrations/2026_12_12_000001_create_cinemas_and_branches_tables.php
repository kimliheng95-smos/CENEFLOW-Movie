<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cinemas', function (Blueprint $table) {
            $table->id();
            $table->string('code', 32)->unique();
            $table->string('name', 150);
            $table->string('tagline', 255)->nullable();
            $table->string('support_email', 150)->nullable();
            $table->string('support_phone', 40)->nullable();
            $table->string('logo_url', 500)->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('cinema_branches', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cinema_id')->constrained('cinemas')->restrictOnDelete();
            $table->string('code', 32)->unique();
            $table->string('name', 150);
            $table->string('city', 100)->default('Phnom Penh');
            $table->string('address', 255);
            $table->string('phone', 40)->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->string('timezone', 64)->default('Asia/Phnom_Penh');
            $table->json('opening_hours_json')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['cinema_id', 'is_active']);
        });

        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('cinema_branch_id')
                ->nullable()
                ->after('uuid')
                ->constrained('cinema_branches')
                ->nullOnDelete();
            $table->index(['cinema_branch_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('cinema_branch_id');
        });
        Schema::dropIfExists('cinema_branches');
        Schema::dropIfExists('cinemas');
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('showtimes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('movie_id')->constrained('movies')->restrictOnDelete();
            $table->foreignId('theater_id')->constrained('theaters')->restrictOnDelete();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->dateTime('starts_at');
            $table->dateTime('ends_at');
            $table->decimal('base_price_usd', 10, 2);
            $table->enum('status', ['SCHEDULED', 'ON_SALE', 'CANCELLED', 'COMPLETED'])->default('ON_SALE');
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['movie_id', 'starts_at']);
            $table->index(['cinema_branch_id', 'starts_at']);
            $table->index(['theater_id', 'starts_at', 'ends_at']);
        });

        Schema::create('showtime_seats', function (Blueprint $table) {
            $table->id();
            $table->foreignId('showtime_id')->constrained('showtimes')->cascadeOnDelete();
            $table->foreignId('seat_id')->constrained('seats')->restrictOnDelete();
            $table->enum('seat_type_snapshot', ['STANDARD', 'VIP', 'COUPLE']);
            $table->decimal('price_usd', 10, 2);
            $table->enum('status', ['AVAILABLE', 'HELD', 'BOOKED', 'BLOCKED'])->default('AVAILABLE');
            $table->foreignId('held_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->dateTime('held_until')->nullable();
            $table->string('blocked_reason', 255)->nullable();
            $table->unsignedInteger('version')->default(0);
            $table->timestamps();

            $table->unique(['showtime_id', 'seat_id'], 'uq_showtime_seats_showtime_seat');
            $table->index(['showtime_id', 'status']);
            $table->index(['status', 'held_until']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('showtime_seats');
        Schema::dropIfExists('showtimes');
    }
};

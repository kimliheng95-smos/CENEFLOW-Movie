<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('promotions', function (Blueprint $table) {
            $table->id();
            $table->string('code', 40)->unique();
            $table->string('name', 150);
            $table->string('description', 255)->nullable();
            $table->enum('discount_type', ['PERCENTAGE', 'FIXED_USD']);
            $table->decimal('discount_value', 10, 2);
            $table->decimal('min_order_usd', 10, 2)->default(0.00);
            $table->decimal('max_discount_usd', 10, 2)->nullable();
            $table->unsignedInteger('max_total_uses')->nullable();
            $table->unsignedInteger('max_uses_per_user')->default(1);
            $table->unsignedInteger('used_count')->default(0);
            $table->dateTime('starts_at');
            $table->dateTime('ends_at');
            $table->boolean('is_active')->default(true);
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['is_active', 'starts_at', 'ends_at']);
        });

        Schema::create('seat_holds', function (Blueprint $table) {
            $table->id();
            $table->uuid('hold_uuid')->unique();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('showtime_id')->constrained('showtimes')->cascadeOnDelete();
            $table->json('seat_ids_json');
            $table->unsignedTinyInteger('seat_count');
            $table->enum('status', ['ACTIVE', 'CONVERTED', 'EXPIRED', 'RELEASED'])->default('ACTIVE');
            $table->dateTime('expires_at');
            $table->dateTime('released_at')->nullable();
            $table->timestamps();

            $table->index(['status', 'expires_at']);
            $table->index(['user_id', 'showtime_id', 'status']);
        });

        Schema::create('bookings', function (Blueprint $table) {
            $table->id();
            $table->string('booking_code', 32)->unique();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('showtime_id')->constrained('showtimes')->restrictOnDelete();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->foreignId('seat_hold_id')->nullable()->constrained('seat_holds')->nullOnDelete();
            $table->foreignId('promotion_id')->nullable()->constrained('promotions')->nullOnDelete();
            $table->unsignedTinyInteger('seat_count');
            $table->decimal('subtotal_usd', 10, 2);
            $table->decimal('discount_usd', 10, 2)->default(0.00);
            $table->decimal('total_usd', 10, 2);
            $table->enum('status', ['PENDING', 'CONFIRMED', 'CANCELLED', 'EXPIRED', 'REFUNDED'])->default('PENDING');
            $table->dateTime('expires_at')->nullable();
            $table->dateTime('confirmed_at')->nullable();
            $table->dateTime('cancelled_at')->nullable();
            $table->string('cancellation_reason', 255)->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'created_at']);
            $table->index(['cinema_branch_id', 'status']);
            $table->index(['status', 'expires_at']);
        });

        Schema::create('booking_seats', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained('bookings')->cascadeOnDelete();
            $table->foreignId('showtime_id')->constrained('showtimes')->restrictOnDelete();
            $table->foreignId('seat_id')->constrained('seats')->restrictOnDelete();
            $table->string('seat_code_snapshot', 16);
            $table->enum('seat_type_snapshot', ['STANDARD', 'VIP', 'COUPLE']);
            $table->decimal('unit_price_usd', 10, 2);
            $table->enum('status', ['PENDING', 'CONFIRMED', 'CANCELLED', 'EXPIRED', 'REFUNDED'])->default('PENDING');
            $table->tinyInteger('active_lock')
                ->nullable()
                ->virtualAs("CASE WHEN status IN ('PENDING', 'CONFIRMED') THEN 1 ELSE NULL END");
            $table->timestamps();

            $table->unique(['showtime_id', 'seat_id', 'active_lock'], 'uq_booking_seats_active_lock');
            $table->unique(['booking_id', 'seat_id'], 'uq_booking_seats_booking_seat');
            $table->index('showtime_id');
        });

        Schema::create('promotion_usages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('promotion_id')->constrained('promotions')->restrictOnDelete();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('booking_id')->unique()->constrained('bookings')->cascadeOnDelete();
            $table->decimal('discount_applied_usd', 10, 2);
            $table->timestamp('created_at')->useCurrent();

            $table->index(['promotion_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('promotion_usages');
        Schema::dropIfExists('booking_seats');
        Schema::dropIfExists('bookings');
        Schema::dropIfExists('seat_holds');
        Schema::dropIfExists('promotions');
    }
};

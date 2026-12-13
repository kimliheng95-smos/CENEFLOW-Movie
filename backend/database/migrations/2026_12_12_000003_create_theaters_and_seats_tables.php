<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('theaters', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->string('name', 100);
            $table->enum('screen_type', ['2D', '3D', 'IMAX', 'VIP_HALL'])->default('2D');
            $table->unsignedSmallInteger('total_rows');
            $table->unsignedSmallInteger('total_cols');
            $table->boolean('is_active')->default(true);
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['cinema_branch_id', 'name']);
            $table->index(['cinema_branch_id', 'is_active']);
        });

        Schema::create('seats', function (Blueprint $table) {
            $table->id();
            $table->foreignId('theater_id')->constrained('theaters')->cascadeOnDelete();
            $table->string('row_label', 8);
            $table->unsignedSmallInteger('seat_number');
            $table->string('seat_code', 16);
            $table->unsignedSmallInteger('row_index');
            $table->unsignedSmallInteger('col_index');
            $table->enum('seat_type', ['STANDARD', 'VIP', 'COUPLE'])->default('STANDARD');
            $table->decimal('price_multiplier', 5, 2)->default(1.00);
            $table->decimal('surcharge_usd', 8, 2)->default(0.00);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['theater_id', 'seat_code']);
            $table->unique(['theater_id', 'row_index', 'col_index']);
            $table->index(['theater_id', 'is_active']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('seats');
        Schema::dropIfExists('theaters');
    }
};

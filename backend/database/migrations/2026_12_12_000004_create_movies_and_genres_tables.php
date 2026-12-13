<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('movies', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 191)->unique();
            $table->string('title', 200);
            $table->string('title_km', 200)->nullable();
            $table->text('synopsis')->nullable();
            $table->unsignedSmallInteger('duration_minutes');
            $table->enum('age_rating', ['G', 'PG', 'PG-13', 'R', 'NC-17'])->default('PG-13');
            $table->string('language', 64)->default('English');
            $table->string('subtitle_language', 64)->nullable()->default('Khmer');
            $table->date('release_date')->nullable();
            $table->string('poster_url', 500)->nullable();
            $table->string('backdrop_url', 500)->nullable();
            $table->string('trailer_url', 500)->nullable();
            $table->enum('status', ['COMING_SOON', 'NOW_SHOWING', 'ENDED'])->default('COMING_SOON');
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['status', 'release_date']);
        });

        Schema::create('genres', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 100)->unique();
            $table->string('name', 100);
            $table->string('name_km', 100)->nullable();
            $table->timestamps();
        });

        Schema::create('movie_genres', function (Blueprint $table) {
            $table->foreignId('movie_id')->constrained('movies')->cascadeOnDelete();
            $table->foreignId('genre_id')->constrained('genres')->cascadeOnDelete();

            $table->primary(['movie_id', 'genre_id']);
            $table->index('genre_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('movie_genres');
        Schema::dropIfExists('genres');
        Schema::dropIfExists('movies');
    }
};

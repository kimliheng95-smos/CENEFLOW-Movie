<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->uuid('payment_uuid')->unique();
            $table->foreignId('booking_id')->constrained('bookings')->restrictOnDelete();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->enum('provider', ['BAKONG_KHQR', 'SANDBOX']);
            $table->enum('currency', ['USD', 'KHR'])->default('USD');
            $table->decimal('amount', 12, 2);
            $table->decimal('exchange_rate_snapshot', 10, 2)->default(4100.00);
            $table->decimal('amount_usd_equivalent', 10, 2);
            $table->string('idempotency_key', 100)->unique();
            $table->string('provider_reference', 128)->nullable();
            $table->text('khqr_payload')->nullable();
            $table->string('khqr_md5', 64)->nullable()->index();
            $table->enum('status', ['INITIATED', 'PENDING', 'PAID', 'FAILED', 'EXPIRED', 'CANCELLED', 'REFUNDED'])->default('INITIATED');
            $table->dateTime('expires_at')->nullable();
            $table->dateTime('paid_at')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->dateTime('refunded_at')->nullable();
            $table->foreignId('refunded_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('refund_reason', 255)->nullable();
            $table->json('metadata_json')->nullable();
            $table->timestamps();

            $table->unique(['provider', 'provider_reference'], 'uq_payments_provider_ref');
            $table->index(['booking_id', 'status']);
            $table->index(['cinema_branch_id', 'status', 'paid_at']);
        });

        Schema::create('payment_webhooks', function (Blueprint $table) {
            $table->id();
            $table->foreignId('payment_id')->nullable()->constrained('payments')->nullOnDelete();
            $table->string('provider', 32);
            $table->string('external_event_id', 128)->nullable();
            $table->char('payload_hash', 64)->index();
            $table->boolean('signature_valid')->default(false);
            $table->enum('processing_status', ['RECEIVED', 'PROCESSED', 'IGNORED_DUPLICATE', 'FAILED'])->default('RECEIVED');
            $table->string('error_message', 255)->nullable();
            $table->json('payload_json');
            $table->json('headers_json')->nullable();
            $table->timestamp('processed_at')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->unique(['provider', 'external_event_id'], 'uq_payment_webhooks_provider_event');
        });

        Schema::create('tickets', function (Blueprint $table) {
            $table->id();
            $table->string('ticket_code', 32)->unique();
            $table->foreignId('booking_id')->unique()->constrained('bookings')->restrictOnDelete();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('showtime_id')->constrained('showtimes')->restrictOnDelete();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->char('token_hash', 64)->unique();
            $table->string('seat_labels_summary', 255);
            $table->enum('status', ['ACTIVE', 'USED', 'VOID', 'EXPIRED'])->default('ACTIVE');
            $table->dateTime('issued_at')->useCurrent();
            $table->dateTime('checked_in_at')->nullable();
            $table->foreignId('checked_in_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            $table->index(['showtime_id', 'status']);
            $table->index(['cinema_branch_id', 'status']);
        });

        Schema::create('ticket_scans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ticket_id')->nullable()->constrained('tickets')->nullOnDelete();
            $table->char('scanned_token_hash', 64);
            $table->foreignId('scanned_by_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('cinema_branch_id')->constrained('cinema_branches')->restrictOnDelete();
            $table->enum('scan_result', ['SUCCESS', 'ALREADY_USED', 'INVALID', 'VOID', 'EXPIRED', 'UNPAID', 'WRONG_BRANCH', 'OUTSIDE_WINDOW']);
            $table->string('device_info', 255)->nullable();
            $table->dateTime('scanned_at')->useCurrent();

            $table->index(['cinema_branch_id', 'scanned_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ticket_scans');
        Schema::dropIfExists('tickets');
        Schema::dropIfExists('payment_webhooks');
        Schema::dropIfExists('payments');
    }
};

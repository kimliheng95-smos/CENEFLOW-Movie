<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $this->renameSimple('cinema_branches', 'opening_hours_json', 'opening_hours');

        $this->renameForeign('users', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'set null');
        $this->renameMySqlSafe(
            'users',
            'preferred_language',
            'language',
            "VARCHAR(10) NOT NULL DEFAULT 'en'",
            "VARCHAR(10) NOT NULL DEFAULT 'en'",
        );

        $this->renameSimple('roles', 'is_branch_scoped', 'is_branch_only');

        $this->renameForeign('theaters', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');

        $this->renameSimple('seats', 'surcharge_usd', 'extra_price_usd');

        $this->renameSimple('movies', 'synopsis', 'description');
        $this->renameMySqlSafe(
            'movies',
            'subtitle_language',
            'subtitle',
            "VARCHAR(64) NULL DEFAULT 'Khmer'",
            "VARCHAR(64) NULL DEFAULT 'Khmer'",
        );

        $this->renameForeign('showtimes', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');

        $this->renameSimple('showtime_seats', 'seat_type_snapshot', 'seat_type');
        $this->renameForeign('showtime_seats', 'held_by_user_id', 'held_by', 'users', 'set null');

        $this->renameSimple('promotions', 'max_total_uses', 'usage_limit');
        $this->renameSimple('promotions', 'max_uses_per_user', 'limit_per_user');

        $this->renameSimple('seat_holds', 'hold_uuid', 'uuid');
        $this->renameSimple('seat_holds', 'seat_ids_json', 'seat_ids');

        $this->renameForeign('bookings', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');
        $this->renameSimple('bookings', 'cancellation_reason', 'cancel_reason');

        $this->renameSimple('booking_seats', 'seat_code_snapshot', 'seat_code');
        $this->renameSimple('booking_seats', 'seat_type_snapshot', 'seat_type');
        $this->renameSimple('booking_seats', 'unit_price_usd', 'price_usd');

        $this->renameSimple('promotion_usages', 'discount_applied_usd', 'discount_usd');

        $this->renameSimple('payments', 'payment_uuid', 'uuid');
        $this->renameForeign('payments', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');
        $this->renameSimple('payments', 'exchange_rate_snapshot', 'exchange_rate');
        $this->renameSimple('payments', 'amount_usd_equivalent', 'amount_usd');
        $this->renameSimple('payments', 'idempotency_key', 'request_key');
        $this->renameSimple('payments', 'provider_reference', 'transaction_ref');
        $this->renameSimple('payments', 'metadata_json', 'metadata');

        $this->renameSimple('payment_webhooks', 'external_event_id', 'event_id');
        $this->renameSimple('payment_webhooks', 'signature_valid', 'is_verified');
        $this->renameMySqlSafe(
            'payment_webhooks',
            'processing_status',
            'status',
            "ENUM('RECEIVED', 'PROCESSED', 'IGNORED_DUPLICATE', 'FAILED') NOT NULL DEFAULT 'RECEIVED'",
        );
        $this->renameSimple('payment_webhooks', 'payload_json', 'payload');
        $this->renameSimple('payment_webhooks', 'headers_json', 'headers');

        $this->renameForeign('tickets', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');
        $this->renameSimple('tickets', 'token_hash', 'qr_hash');
        $this->renameSimple('tickets', 'encrypted_token', 'qr_token');
        $this->renameSimple('tickets', 'seat_labels_summary', 'seat_labels');

        $this->renameSimple('ticket_scans', 'scanned_token_hash', 'qr_hash');
        $this->renameForeign('ticket_scans', 'scanned_by_user_id', 'scanned_by', 'users', 'restrict');
        $this->renameForeign('ticket_scans', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'restrict');
        $this->renameSimple('ticket_scans', 'scan_result', 'result');

        $this->renameSimple('notifications', 'data_json', 'data');

        $this->renameForeign('audit_logs', 'actor_id', 'user_id', 'users', 'set null');
        $this->renameForeign('audit_logs', 'cinema_branch_id', 'branch_id', 'cinema_branches', 'set null');
        $this->renameSimple('audit_logs', 'entity_type', 'target_type');
        $this->renameSimple('audit_logs', 'entity_id', 'target_id');
        $this->renameSimple('audit_logs', 'old_values_json', 'old_values');
        $this->renameSimple('audit_logs', 'new_values_json', 'new_values');

        $this->renameMySqlSafe(
            'settings',
            'value_type',
            'type',
            "ENUM('STRING', 'INT', 'DECIMAL', 'BOOL', 'JSON') NOT NULL DEFAULT 'STRING'",
        );
    }

    public function down(): void
    {
        $this->renameMySqlSafe(
            'settings',
            'type',
            'value_type',
            "ENUM('STRING', 'INT', 'DECIMAL', 'BOOL', 'JSON') NOT NULL DEFAULT 'STRING'",
        );

        $this->renameSimple('audit_logs', 'new_values', 'new_values_json');
        $this->renameSimple('audit_logs', 'old_values', 'old_values_json');
        $this->renameSimple('audit_logs', 'target_id', 'entity_id');
        $this->renameSimple('audit_logs', 'target_type', 'entity_type');
        $this->renameForeign('audit_logs', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'set null');
        $this->renameForeign('audit_logs', 'user_id', 'actor_id', 'users', 'set null');

        $this->renameSimple('notifications', 'data', 'data_json');

        $this->renameSimple('ticket_scans', 'result', 'scan_result');
        $this->renameForeign('ticket_scans', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');
        $this->renameForeign('ticket_scans', 'scanned_by', 'scanned_by_user_id', 'users', 'restrict');
        $this->renameSimple('ticket_scans', 'qr_hash', 'scanned_token_hash');

        $this->renameSimple('tickets', 'seat_labels', 'seat_labels_summary');
        $this->renameSimple('tickets', 'qr_token', 'encrypted_token');
        $this->renameSimple('tickets', 'qr_hash', 'token_hash');
        $this->renameForeign('tickets', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');

        $this->renameSimple('payment_webhooks', 'headers', 'headers_json');
        $this->renameSimple('payment_webhooks', 'payload', 'payload_json');
        $this->renameMySqlSafe(
            'payment_webhooks',
            'status',
            'processing_status',
            "ENUM('RECEIVED', 'PROCESSED', 'IGNORED_DUPLICATE', 'FAILED') NOT NULL DEFAULT 'RECEIVED'",
        );
        $this->renameSimple('payment_webhooks', 'is_verified', 'signature_valid');
        $this->renameSimple('payment_webhooks', 'event_id', 'external_event_id');

        $this->renameSimple('payments', 'metadata', 'metadata_json');
        $this->renameSimple('payments', 'transaction_ref', 'provider_reference');
        $this->renameSimple('payments', 'request_key', 'idempotency_key');
        $this->renameSimple('payments', 'amount_usd', 'amount_usd_equivalent');
        $this->renameSimple('payments', 'exchange_rate', 'exchange_rate_snapshot');
        $this->renameForeign('payments', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');
        $this->renameSimple('payments', 'uuid', 'payment_uuid');

        $this->renameSimple('promotion_usages', 'discount_usd', 'discount_applied_usd');

        $this->renameSimple('booking_seats', 'price_usd', 'unit_price_usd');
        $this->renameSimple('booking_seats', 'seat_type', 'seat_type_snapshot');
        $this->renameSimple('booking_seats', 'seat_code', 'seat_code_snapshot');

        $this->renameSimple('bookings', 'cancel_reason', 'cancellation_reason');
        $this->renameForeign('bookings', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');

        $this->renameSimple('seat_holds', 'seat_ids', 'seat_ids_json');
        $this->renameSimple('seat_holds', 'uuid', 'hold_uuid');

        $this->renameSimple('promotions', 'limit_per_user', 'max_uses_per_user');
        $this->renameSimple('promotions', 'usage_limit', 'max_total_uses');

        $this->renameForeign('showtime_seats', 'held_by', 'held_by_user_id', 'users', 'set null');
        $this->renameSimple('showtime_seats', 'seat_type', 'seat_type_snapshot');

        $this->renameForeign('showtimes', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');

        $this->renameMySqlSafe(
            'movies',
            'subtitle',
            'subtitle_language',
            "VARCHAR(64) NULL DEFAULT 'Khmer'",
        );
        $this->renameSimple('movies', 'description', 'synopsis');

        $this->renameSimple('seats', 'extra_price_usd', 'surcharge_usd');

        $this->renameForeign('theaters', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'restrict');

        $this->renameSimple('roles', 'is_branch_only', 'is_branch_scoped');

        $this->renameMySqlSafe(
            'users',
            'language',
            'preferred_language',
            "VARCHAR(10) NOT NULL DEFAULT 'en'",
        );
        $this->renameForeign('users', 'branch_id', 'cinema_branch_id', 'cinema_branches', 'set null');

        $this->renameSimple('cinema_branches', 'opening_hours', 'opening_hours_json');
    }

    private function renameMySqlSafe(
        string $table,
        string $from,
        string $to,
        string $mysqlDefinition,
        ?string $repairTargetDefinition = null,
    ): void {
        if (! Schema::hasTable($table)) {
            return;
        }

        $driver = Schema::getConnection()->getDriverName();
        $isMySqlFamily = in_array($driver, ['mysql', 'mariadb'], true);

        if (Schema::hasColumn($table, $to)) {
            // Repair double-escaped MariaDB <10.5.2 defaults if target was already created earlier.
            if ($isMySqlFamily && $repairTargetDefinition !== null) {
                DB::statement("ALTER TABLE `{$table}` MODIFY `{$to}` {$repairTargetDefinition}");
            }

            return;
        }

        if (! Schema::hasColumn($table, $from)) {
            return;
        }

        if ($isMySqlFamily) {
            DB::statement("ALTER TABLE `{$table}` CHANGE `{$from}` `{$to}` {$mysqlDefinition}");

            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($from, $to): void {
            $blueprint->renameColumn($from, $to);
        });
    }

    private function renameSimple(string $table, string $from, string $to): void
    {
        if (! Schema::hasTable($table) || ! Schema::hasColumn($table, $from) || Schema::hasColumn($table, $to)) {
            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($from, $to): void {
            $blueprint->renameColumn($from, $to);
        });
    }

    private function renameForeign(string $table, string $from, string $to, string $referencedTable, string $onDelete): void
    {
        if (! Schema::hasTable($table) || ! Schema::hasColumn($table, $from) || Schema::hasColumn($table, $to)) {
            return;
        }

        $isSqlite = Schema::getConnection()->getDriverName() === 'sqlite';
        foreach (Schema::getForeignKeys($table) as $fk) {
            if (in_array($from, $fk['columns'], true)) {
                Schema::table($table, function (Blueprint $blueprint) use ($fk, $from, $isSqlite): void {
                    if ($isSqlite) {
                        $blueprint->dropForeign([$from]);
                    } else {
                        $blueprint->dropForeign($fk['name']);
                    }
                });
            }
        }

        Schema::table($table, function (Blueprint $blueprint) use ($from, $to): void {
            $blueprint->renameColumn($from, $to);
        });

        Schema::table($table, function (Blueprint $blueprint) use ($to, $referencedTable, $onDelete): void {
            $blueprint->foreign($to)->references('id')->on($referencedTable)->onDelete($onDelete);
        });
    }
};

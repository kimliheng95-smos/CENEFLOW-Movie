<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Actor tracking belongs in audit_logs / ticket_scans rather than duplicated per row.
        $this->dropForeignColumn('movies', 'created_by');
        $this->dropForeignColumn('showtimes', 'created_by');
        $this->dropForeignColumn('promotions', 'created_by');
        $this->dropForeignColumn('settings', 'updated_by');
        $this->dropForeignColumn('role_user', 'assigned_by');
        $this->dropForeignColumn('payments', 'verified_by');
        $this->dropForeignColumn('payments', 'refunded_by');
        $this->dropForeignColumn('tickets', 'checked_in_by');

        // Duplicate timestamps already represented by created_at.
        $this->dropSimpleColumn('tickets', 'issued_at');
        $this->dropSimpleColumn('notifications', 'sent_at');
    }

    public function down(): void
    {
        $this->restoreUserForeignColumn('movies', 'created_by');
        $this->restoreUserForeignColumn('showtimes', 'created_by');
        $this->restoreUserForeignColumn('promotions', 'created_by');
        $this->restoreUserForeignColumn('settings', 'updated_by');
        $this->restoreUserForeignColumn('role_user', 'assigned_by');
        $this->restoreUserForeignColumn('payments', 'verified_by');
        $this->restoreUserForeignColumn('payments', 'refunded_by');
        $this->restoreUserForeignColumn('tickets', 'checked_in_by');

        if (Schema::hasTable('tickets') && ! Schema::hasColumn('tickets', 'issued_at')) {
            Schema::table('tickets', function (Blueprint $table): void {
                $table->timestamp('issued_at')->nullable()->after('status');
            });
        }

        if (Schema::hasTable('notifications') && ! Schema::hasColumn('notifications', 'sent_at')) {
            Schema::table('notifications', function (Blueprint $table): void {
                $table->timestamp('sent_at')->nullable()->after('read_at');
            });
        }
    }

    private function dropForeignColumn(string $table, string $column): void
    {
        if (! Schema::hasTable($table) || ! Schema::hasColumn($table, $column)) {
            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($column): void {
            $blueprint->dropConstrainedForeignId($column);
        });
    }

    private function dropSimpleColumn(string $table, string $column): void
    {
        if (! Schema::hasTable($table) || ! Schema::hasColumn($table, $column)) {
            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($column): void {
            $blueprint->dropColumn($column);
        });
    }

    private function restoreUserForeignColumn(string $table, string $column): void
    {
        if (! Schema::hasTable($table) || Schema::hasColumn($table, $column)) {
            return;
        }

        Schema::table($table, function (Blueprint $blueprint) use ($column): void {
            $blueprint->foreignId($column)->nullable()->constrained('users')->nullOnDelete();
        });
    }
};

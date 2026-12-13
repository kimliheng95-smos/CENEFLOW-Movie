<?php

namespace App\Modules\Reports\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\AuditLog;
use App\Models\Setting;
use App\Modules\Reports\Resources\AuditLogResource;
use App\Modules\Reports\Resources\SettingResource;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SystemAdminController extends Controller
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function auditLogs(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = AuditLog::query()->with('actor:id,full_name,email')->orderByDesc('id');

        if (! $actor->isSuperAdmin()) {
            $query->where('branch_id', $actor->branch_id);
        } elseif ($request->filled('cinema_branch_id')) {
            $query->where('branch_id', (int) $request->query('cinema_branch_id'));
        }

        if ($request->filled('entity_type')) {
            $query->where('target_type', $request->query('entity_type'));
        }

        $paginator = $query->paginate(30);

        return ApiResponse::paginated($paginator, AuditLogResource::collection($paginator));
    }

    public function settings(): JsonResponse
    {
        return ApiResponse::success(SettingResource::collection(Setting::query()->orderBy('key')->get()));
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $data = $request->validate([
            'settings' => ['required', 'array', 'min:1'],
            'settings.*.key' => ['required', 'string', 'exists:settings,key'],
            'settings.*.value' => ['required', 'string'],
        ]);

        $updated = [];
        foreach ($data['settings'] as $item) {
            $setting = Setting::query()->where('key', $item['key'])->firstOrFail();
            $oldValue = $setting->value;
            $setting->forceFill([
                'value' => $item['value'],
            ])->save();

            $this->auditLogger->log(
                action: 'setting.updated',
                entityType: 'settings',
                entityId: $setting->id,
                oldValues: ['key' => $setting->key, 'value' => $oldValue],
                newValues: ['key' => $setting->key, 'value' => $setting->value],
                actor: $request->user(),
            );

            $updated[] = $setting->fresh();
        }

        return ApiResponse::success(SettingResource::collection(collect($updated)), 'Settings updated.');
    }
}

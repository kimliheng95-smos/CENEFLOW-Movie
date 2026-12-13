<?php

namespace App\Modules\Promotions\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Promotion;
use App\Modules\Promotions\Resources\PromotionResource;
use App\Services\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PromotionController extends Controller
{
    public function __construct(private readonly AuditLogger $auditLogger) {}

    public function publicActive(): JsonResponse
    {
        $now = now('UTC');
        $promos = Promotion::query()
            ->where('is_active', true)
            ->where('starts_at', '<=', $now)
            ->where('ends_at', '>=', $now)
            ->orderByDesc('id')
            ->get();

        return ApiResponse::success(PromotionResource::collection($promos));
    }

    public function index(): JsonResponse
    {
        $paginator = Promotion::query()->orderByDesc('id')->paginate(20);

        return ApiResponse::paginated($paginator, PromotionResource::collection($paginator));
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'code' => ['required', 'string', 'max:40', 'unique:promotions,code'],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:255'],
            'discount_type' => ['required', 'in:PERCENTAGE,FIXED_USD'],
            'discount_value' => ['required', 'numeric', 'min:0.01'],
            'min_order_usd' => ['nullable', 'numeric', 'min:0'],
            'max_discount_usd' => ['nullable', 'numeric', 'min:0'],
            'max_total_uses' => ['nullable', 'integer', 'min:1'],
            'max_uses_per_user' => ['nullable', 'integer', 'min:1'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['required', 'date', 'after:starts_at'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $promo = Promotion::query()->create([
            'code' => strtoupper($data['code']),
            'name' => $data['name'],
            'description' => $data['description'] ?? null,
            'discount_type' => $data['discount_type'],
            'discount_value' => $data['discount_value'],
            'min_order_usd' => $data['min_order_usd'] ?? 0,
            'max_discount_usd' => $data['max_discount_usd'] ?? null,
            'usage_limit' => $data['max_total_uses'] ?? null,
            'limit_per_user' => $data['max_uses_per_user'] ?? 1,
            'starts_at' => $data['starts_at'],
            'ends_at' => $data['ends_at'],
            'is_active' => $data['is_active'] ?? true,
        ]);

        $this->auditLogger->log(
            action: 'promotion.created',
            entityType: 'promotions',
            entityId: $promo->id,
            newValues: ['code' => $promo->code, 'discount_type' => $promo->discount_type, 'discount_value' => $promo->discount_value],
            actor: $request->user(),
        );

        return ApiResponse::created(new PromotionResource($promo), 'Promotion created.');
    }

    public function update(Request $request, Promotion $promotion): JsonResponse
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string', 'max:255'],
            'ends_at' => ['sometimes', 'date'],
            'max_total_uses' => ['sometimes', 'nullable', 'integer', 'min:1'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        if (array_key_exists('max_total_uses', $data)) {
            $data['usage_limit'] = $data['max_total_uses'];
            unset($data['max_total_uses']);
        }

        $old = $promotion->only(['name', 'ends_at', 'usage_limit', 'is_active']);
        $promotion->fill($data)->save();
        $fresh = $promotion->fresh();

        $this->auditLogger->log(
            action: 'promotion.updated',
            entityType: 'promotions',
            entityId: $fresh->id,
            oldValues: $old,
            newValues: $fresh->only(['name', 'ends_at', 'usage_limit', 'is_active']),
            actor: $request->user(),
        );

        return ApiResponse::success(new PromotionResource($fresh), 'Promotion updated.');
    }
}

<?php

namespace App\Http\Middleware;

use App\Http\Responses\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class BranchScopeMiddleware
{
    /**
     * Ensures branch-scoped staff have an assigned cinema_branch_id and
     * prevents cross-branch queries/mutations via request branch parameters.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        if (! $user) {
            return ApiResponse::error('Authentication required.', 'UNAUTHENTICATED', 401);
        }

        if ($user->isSuperAdmin()) {
            return $next($request);
        }

        if ($user->isBranchScoped() && $user->branch_id === null) {
            return ApiResponse::error('Your staff account is not assigned to a cinema branch.', 'BRANCH_FORBIDDEN', 403);
        }

        $requestedBranchId = $request->input('cinema_branch_id') ?? $request->query('cinema_branch_id') ?? $request->input('branch_id') ?? $request->query('branch_id');
        if ($requestedBranchId !== null && $user->isBranchScoped() && (int) $requestedBranchId !== (int) $user->branch_id) {
            return ApiResponse::error('Cross-branch access is strictly forbidden.', 'BRANCH_FORBIDDEN', 403);
        }

        return $next($request);
    }
}

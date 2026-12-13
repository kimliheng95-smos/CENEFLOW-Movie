<?php

namespace App\Http\Middleware;

use App\Http\Responses\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RoleMiddleware
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();
        if (! $user) {
            return ApiResponse::error('Authentication required.', 'UNAUTHENTICATED', 401);
        }

        if (! $user->hasAnyRole($roles)) {
            return ApiResponse::error('You do not have the required role for this action.', 'FORBIDDEN', 403);
        }

        return $next($request);
    }
}

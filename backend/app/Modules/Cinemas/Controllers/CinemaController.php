<?php

namespace App\Modules\Cinemas\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Cinema;
use App\Modules\Cinemas\Resources\CinemaResource;
use Illuminate\Http\JsonResponse;

class CinemaController extends Controller
{
    public function index(): JsonResponse
    {
        $cinemas = Cinema::query()->where('is_active', true)->orderBy('id')->get();

        return ApiResponse::success(CinemaResource::collection($cinemas));
    }
}

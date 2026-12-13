<?php

namespace App\Modules\Movies\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Genre;
use App\Modules\Movies\Requests\StoreGenreRequest;
use App\Modules\Movies\Resources\GenreResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Str;

class GenreController extends Controller
{
    public function index(): JsonResponse
    {
        return ApiResponse::success(GenreResource::collection(Genre::query()->orderBy('name')->get()));
    }

    public function store(StoreGenreRequest $request): JsonResponse
    {
        $data = $request->validated();
        $genre = Genre::query()->create([
            'slug' => $data['slug'] ?? Str::slug($data['name']),
            'name' => $data['name'],
            'name_km' => $data['name_km'] ?? null,
        ]);

        return ApiResponse::created(new GenreResource($genre), 'Genre created.');
    }
}

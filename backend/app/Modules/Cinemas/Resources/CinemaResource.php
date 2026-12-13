<?php

namespace App\Modules\Cinemas\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CinemaResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'code' => $this->code,
            'name' => $this->name,
            'tagline' => $this->tagline,
            'support_email' => $this->support_email,
            'support_phone' => $this->support_phone,
            'logo_url' => $this->logo_url,
            'is_active' => $this->is_active,
        ];
    }
}

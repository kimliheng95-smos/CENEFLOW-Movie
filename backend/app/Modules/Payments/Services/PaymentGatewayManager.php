<?php

namespace App\Modules\Payments\Services;

use App\Modules\Payments\Contracts\PaymentGatewayInterface;
use App\Modules\Payments\Gateways\BakongKhqrGateway;
use App\Modules\Payments\Gateways\SandboxPaymentGateway;

class PaymentGatewayManager
{
    public function __construct(
        private readonly SandboxPaymentGateway $sandboxGateway,
        private readonly BakongKhqrGateway $bakongGateway,
    ) {}

    public function activeGateway(): PaymentGatewayInterface
    {
        $mode = strtolower((string) config('cineflow.payment.mode', 'sandbox'));

        if ($mode === 'bakong' || app()->isProduction()) {
            return $this->bakongGateway;
        }

        return $this->sandboxGateway;
    }

    public function gatewayForProvider(string $provider): PaymentGatewayInterface
    {
        return match (strtoupper($provider)) {
            'BAKONG_KHQR', 'BAKONG' => $this->bakongGateway,
            default => $this->sandboxGateway,
        };
    }
}

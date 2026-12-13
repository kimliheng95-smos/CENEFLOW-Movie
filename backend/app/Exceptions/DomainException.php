<?php

namespace App\Exceptions;

use Exception;

class DomainException extends Exception
{
    public function __construct(
        string $message,
        public readonly string $errorCode,
        public readonly int $statusCode = 422,
        public readonly array $errors = [],
    ) {
        parent::__construct($message, $statusCode);
    }
}

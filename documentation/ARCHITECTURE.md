# CINEFLOW — System Architecture Document

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Architecture Style:** Modular Monolith (Laravel Backend) + Decoupled Mobile (Flutter) & Web (Angular) Clients

---

## 1. High-Level System Topology

```mermaid
flowchart TB
    subgraph Clients["Client Applications"]
        Flutter["Flutter Customer App (Android & iOS)"]
        Angular["Angular Admin & Staff Dashboard"]
    end

    subgraph Edge["Edge / Gateway"]
        Nginx["Nginx Reverse Proxy + TLS / HTTPS"]
    end

    subgraph Core["Laravel Modular Monolith (/api/v1)"]
        API["REST Controllers, FormRequests & API Resources"]
        Auth["Sanctum Auth & RBAC Middleware"]
        BookingEngine["Seat Booking & Locking Service"]
        PaymentAdapter["Payment Gateway Adapter (Bakong KHQR / Sandbox)"]
        TicketEngine["QR Token & Atomic Check-in Service"]
        QueueWorkers["Queue Workers & Hold Expiration Scheduler"]
    end

    subgraph Data["Data & Messaging Infrastructure"]
        MySQL["MySQL 8+ (Primary Transactional DB)"]
        CacheQueue["Local: MySQL Queue & Cache | Staging/Prod: Redis"]
        Reverb["Staging/Prod: Laravel Reverb WebSockets"]
    end

    subgraph External["External Services"]
        Bakong["Bakong KHQR / Sandbox Simulator"]
        FCM["Firebase Cloud Messaging (FCM)"]
    end

    Flutter --> Nginx
    Angular --> Nginx
    Nginx --> API
    API --> Auth
    Auth --> BookingEngine
    Auth --> PaymentAdapter
    Auth --> TicketEngine
    BookingEngine --> MySQL
    PaymentAdapter --> MySQL
    PaymentAdapter --> Bakong
    TicketEngine --> MySQL
    QueueWorkers --> CacheQueue
    QueueWorkers --> MySQL
    QueueWorkers --> FCM
    BookingEngine -.-> Reverb
    Reverb -.-> Flutter
    Reverb -.-> Angular
```

---

## 2. Why Modular Monolith?

1. **Single Source of Truth:** All validation, pricing, seat availability, RBAC, and financial state transitions execute inside Laravel; neither Flutter nor Angular duplicates business logic.
2. **Strict Domain Boundaries:** Modules communicate through well-defined Service classes, DTOs, and Domain Events, avoiding cross-module spaghetti queries while preserving ACID database transactions across `Hold → Booking → Payment → Ticket`.
3. **Future Extraction Ready:** Each module under `app/Modules/` encapsulates its own Routes, Controllers, Requests, Services, Repositories, and Tests, allowing high-throughput components (e.g., Notifications or Reporting) to extract cleanly later if needed.

---

## 3. Laravel Backend Structure (Phase 4.2)

```text
backend/
└── app/
    ├── Modules/
    │   ├── Authentication/   # Login, register, logout, Sanctum tokens, password reset
    │   ├── Users/            # Profile, staff management, role assignments, FCM device tokens
    │   ├── Cinemas/          # Cinema brand & cinema_branches CRUD, branch scoping
    │   ├── Movies/           # Movies, genres, media metadata, release status
    │   ├── Theaters/         # Screens/theaters, grid metadata, seat layout generator
    │   ├── Seats/            # Seat definitions (STANDARD, VIP, COUPLE) & pricing tiers
    │   ├── Showtimes/        # Screening schedules, overlap checks, showtime seat provisioning
    │   ├── Bookings/         # Seat hold engine, FOR UPDATE locking, checkout, cancellation
    │   ├── Payments/         # PaymentGatewayInterface, Bakong KHQR, Sandbox, Webhooks, Refunds
    │   ├── Tickets/          # Ticket issuance, SHA-256 token hashing, Staff atomic QR scan
    │   ├── Promotions/       # Promo codes, validation rules, redemption tracking
    │   └── Reports/          # Revenue, occupancy, branch sales, audit log & export queries
    ├── Http/
    │   ├── Middleware/       # RoleMiddleware, PermissionMiddleware, BranchScopeMiddleware
    │   └── Responses/        # Standardized API envelope & exception mapper
    ├── Models/               # Shared Eloquent base models / traits (HasAuditLog, UsesUtc)
    ├── Services/             # Shared CurrencyConverter, AuditLogger, IdempotencyService
    ├── Jobs/                 # ReleaseExpiredSeatHoldsJob, SendPushNotificationJob
    ├── Events/               # SeatStatusUpdated, BookingConfirmed, PaymentVerified
    └── Notifications/        # FCM & Email notification channels
```

---

## 4. Critical Subsystems

### 4.1 Seat Booking & Concurrency Engine

```mermaid
sequenceDiagram
    participant C1 as Customer A
    participant C2 as Customer B
    participant API as Booking Service
    participant DB as MySQL (InnoDB)
    participant WS as Event Broadcaster

    par Concurrent Requests for Seat D5
        C1->>API: POST /bookings/holds (showtime=10, seats=[D5])
        C2->>API: POST /bookings/holds (showtime=10, seats=[D5])
    end

    API->>DB: BEGIN TRANSACTION (C1)
    API->>DB: SELECT * FROM showtime_seats WHERE showtime_id=10 AND seat_id IN (D5) ORDER BY id ASC FOR UPDATE
    Note over DB: C2 transaction blocks waiting on InnoDB row lock for D5
    DB-->>API: D5 status = AVAILABLE
    API->>DB: UPDATE showtime_seats SET status='HELD', held_until=NOW+5m WHERE id=...
    API->>DB: INSERT INTO seat_holds (...)
    API->>DB: COMMIT (C1)
    API-->>C1: 201 Created (hold_uuid, expires_at)
    API--)WS: Broadcast SeatStatusUpdated (D5 = HELD)

    Note over DB: Lock released; C2 reads updated committed row
    DB-->>API: D5 status = HELD
    API->>DB: ROLLBACK (C2)
    API-->>C2: 409 Conflict (unavailable_seats: ["D5"])
```

**Defense-in-Depth Concurrency Layers:**
1. **Consistent Lock Ordering:** Seats are always sorted by primary key (`ORDER BY id ASC`) before `FOR UPDATE` to prevent circular lock wait deadlocks when customers select multiple overlapping seats in reverse order (`[D6, D5]` vs `[D5, D6]`).
2. **Storage-Engine Unique Guards:**
   - `showtime_seats`: `UNIQUE (showtime_id, seat_id)`.
   - `booking_seats`: Virtual generated column `active_lock` (`1` when `status IN ('PENDING', 'CONFIRMED')`, `NULL` otherwise) + `UNIQUE (showtime_id, seat_id, active_lock)`. Even if application logic ever had a bug, MySQL strictly forbids two active bookings for the same seat.
3. **Optional Redis Distributed Mutex (Staging/Prod):** Pre-filters hot contention before hitting InnoDB row locks without becoming a single point of correctness failure.
4. **Immediate + Background Expiration:** Checkout validates `seat_holds.expires_at > UTC_NOW()`, and `ReleaseExpiredSeatHoldsJob` runs every minute to reclaim abandoned holds.

---

### 4.2 Payment Gateway Adapter Pattern (`USD` & `KHR`)

```mermaid
flowchart LR
    Service["PaymentService"] --> Interface["PaymentGatewayInterface"]
    Interface --> Bakong["BakongKhqrGateway (EMVCo KHQR + Bakong API)"]
    Interface --> Sandbox["SandboxPaymentGateway (Local/Staging Test Simulator)"]
```

- **Unified Interface Methods:**
  - `createQrCharge(PaymentChargeRequest $req): KhqrPayloadResult`
  - `queryTransactionStatus(Payment $payment): PaymentVerificationResult`
  - `verifyAndParseWebhook(Request $request): WebhookVerificationResult`
  - `refundTransaction(Payment $payment, float $amount, string $reason): RefundResult`
- **Dual Currency Handling (`USD` / `KHR`):**
  - Base showtime and seat tier prices are maintained in `USD` (with configurable exchange rate `settings.usd_to_khr_rate`, e.g., `4100`).
  - When a customer selects **`KHR`**, the exact payable KHR amount and exchange rate are computed server-side at payment initiation and persisted permanently on the `payments` row (`currency`, `amount`, `exchange_rate_snapshot`).
- **Verification Flow:**
  1. `POST /api/v1/bookings` creates `PENDING` booking and `PENDING` payment with Dynamic KHQR string & `md5` / `bill_number` reference.
  2. Confirmation occurs ONLY via:
     - Signed provider webhook (`POST /api/v1/webhooks/payments/{provider}`), OR
     - Backend polling `queryTransactionStatus()` triggered by client status check / scheduled reconciliation job, OR
     - Sandbox simulator endpoint (`POST /api/v1/payments/{id}/sandbox-simulate`) active **only** when `PAYMENT_MODE=sandbox`.

---

### 4.3 E-Ticket & Atomic QR Validation

- Upon verified payment, `TicketIssuanceService` generates:
  - Cryptographically secure 32-byte random token (`random_bytes(32)` -> URL-safe string).
  - `token_hash = hash('sha256', $rawToken)` stored in `tickets.token_hash` (plain token is never persisted in DB; returned in signed API ticket payload and cached securely in Flutter).
  - QR payload JSON/compact string: `CF1:<ticket_code>:<raw_token>`.
- When Ticket Staff scans the QR code:
  - Backend hashes `<raw_token>`, runs `SELECT ... FOR UPDATE` on `tickets`, verifies `status = ACTIVE`, `booking.status = CONFIRMED`, branch authorization, and showtime check-in window, updates `status = USED`, records `ticket_scans`, and commits atomically.

---

### 4.4 Local vs. Staging/Production Infrastructure Profile

| Concern | Local Development (Windows / XAMPP) | Staging & Production |
| :--- | :--- | :--- |
| **HTTP & API** | `php artisan serve` / Apache | Nginx + PHP-FPM + TLS 1.3 |
| **Database** | Local MySQL 8+ (`127.0.0.1:3306`) | Managed MySQL 8+ (Automated Encrypted Backups) |
| **Cache** | `CACHE_STORE=database` | `CACHE_STORE=redis` |
| **Queue** | `QUEUE_CONNECTION=database` (`php artisan queue:work`) | `QUEUE_CONNECTION=redis` (Supervisor workers) |
| **Distributed Lock** | MySQL InnoDB Row Locks (`FOR UPDATE`) | MySQL InnoDB + Redis Atomic Locks |
| **Real-time WS** | `BROADCAST_CONNECTION=log` (Polling fallback in local) | `BROADCAST_CONNECTION=reverb` (Laravel Reverb WSS) |
| **Payment** | `PAYMENT_MODE=sandbox` (`SandboxPaymentGateway`) | `PAYMENT_MODE=bakong` (`BakongKhqrGateway`) |
| **Push Notifications** | FCM dry-run / test Firebase project | Production Firebase Cloud Messaging |

---

## 5. Cross-Cutting Standards

- **API Versioning:** All endpoints prefixed with `/api/v1`.
- **Standard Response Envelope:** Uniform JSON structure (`success`, `message`, `data`, `meta`, `errors`, `request_id`).
- **Timestamps:** DB columns store UTC; API outputs ISO-8601 UTC (`2026-12-12T10:30:00Z`) plus optional display timezone hint `Asia/Phnom_Penh`.
- **Soft Deletes & Audit Logs:** Historical entities use `deleted_at`; sensitive mutations log before/after JSON snapshots to `audit_logs`.

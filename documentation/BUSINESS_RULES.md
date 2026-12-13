# CINEFLOW — Business Rules & Use Cases

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Applies To:** Laravel Backend (Authoritative Enforcer), Flutter App, Angular Admin & Staff Dashboard

---

## 1. Core Business Rules

### `BR-01` — Zero Double Booking Guarantee
A physical seat in a specific showtime (`showtime_id, seat_id`) can never be held or booked by two customers simultaneously.
- Enforced at the database level via:
  1. `UNIQUE KEY (showtime_id, seat_id)` on `showtime_seats`.
  2. Pessimistic row-level locking (`SELECT ... FOR UPDATE`) inside a database transaction when holding, blocking, or confirming seats.
  3. Generated active-lock unique index on `booking_seats` preventing two `PENDING` or `CONFIRMED` booking rows for the same `(showtime_id, seat_id)`.

### `BR-02` — Timed Seat Hold Expiration
Every customer seat hold MUST have a finite expiration timestamp (`expires_at`).
- Default hold duration: **`300` seconds (5 minutes)**, configurable via `settings.key = 'seat_hold_ttl_seconds'`.
- Expired holds are treated as invalid immediately by checkout endpoints (checked against `UTC_TIMESTAMP()`, not waiting for the background job) AND cleaned up asynchronously by `ReleaseExpiredSeatHoldsJob`.
- A customer cannot hold more than `max_seats_per_booking` seats (default `8`) in a single hold/booking, and holding new seats for the same showtime replaces or extends per explicit policy (default: replaces previous active unpaid hold by the same user on the same showtime so users don't hoard seats across retries).

### `BR-03` — Payment-Verified Confirmation Only
A booking MUST NEVER transition to `CONFIRMED` based solely on a client request (e.g., tapping "I Have Paid" in Flutter).
- The client triggers either payment polling (`GET /api/v1/payments/{id}/status`) or waits for real-time push/WebSocket confirmation.
- The backend transitions `bookings.status` to `CONFIRMED` **only** after verifying a matching `PAID` result from the configured Payment Gateway Adapter (Bakong KHQR API check or signed webhook, or authorized Sandbox simulator confirmation), validating:
  - `provider_reference` / `transaction_id` matches the initiated payment
  - Paid `amount` and `currency` (`USD` or `KHR`) match expected payment total within exact precision
  - Transaction has not already been claimed by another payment record

### `BR-04` — Single-Use Atomic QR Ticket Check-In
Each E-Ticket QR code can be used for cinema entry **exactly once**.
- The QR code stores an opaque random token + ticket code; the database stores only its `SHA-256` hash (`tickets.token_hash`).
- Staff check-in executes inside a database transaction locking the `tickets` row (`FOR UPDATE`) and verifying:
  1. Ticket exists and token hash matches.
  2. Associated booking status is `CONFIRMED` and payment status is `PAID`.
  3. Ticket status is `ACTIVE` (not `USED`, `VOID`, or `EXPIRED`).
  4. Staff member's assigned `cinema_branch_id` matches the ticket's branch (unless `super_admin`).
  5. Current UTC time is within the valid check-in window (configurable, e.g., `60 minutes` before `starts_at` until `showtimes.ends_at`).
- On success, `tickets.status` becomes `USED`, `checked_in_at` and `checked_in_by` are recorded, and an entry is appended to `ticket_scans`.

### `BR-05` — Showtime Cutoff Enforcement
Customers cannot create seat holds, initiate bookings, or start payments for a showtime that has already begun (`now_utc >= showtimes.starts_at`, or optional `booking_cutoff_minutes` before start).
- Existing unpaid `PENDING` holds/bookings whose showtime starts before payment completes cannot be confirmed cleanly without admin/cashier handling; standard checkout rejects expired showtimes.

### `BR-06` — Immutable Confirmed Payment History & Mandatory Audit Trail
Once a payment reaches `PAID`, its `amount`, `currency`, `provider`, `provider_reference`, and `paid_at` are **immutable**.
- Any admin or cashier action (manual sandbox/cashier reconciliation, refund initiation, booking cancellation override, seat blocking, role assignment, or setting modification) MUST write an immutable record in `audit_logs` capturing `actor_id`, `action`, `entity_type`, `entity_id`, `old_values`, `new_values`, `ip_address`, `user_agent`, and `created_at`.

### `BR-07` — Backend Source of Truth (Pricing & Seat State)
Clients never supply authoritative seat availability, seat prices, exchange rates, or promo discounts.
- Server computes seat price per tier (`STANDARD`, `VIP`, `COUPLE`):
  - `seat_final_price = showtimes.base_price_usd * seat_type_multiplier` (or explicit `showtime_seats.price_usd` snapshot frozen when showtime is created).
  - `KHR` conversions use the locked `settings.usd_to_khr_rate` (default `4100`) rounded to nearest `100 KHR` (configurable rule) and snapshotted on the `payments` row at initiation.

### `BR-08` — Branch Isolation
Branch-assigned staff (`cinema_admin`, `ticket_staff`, and branch-scoped `cashier` / `booking_manager`) can view and mutate ONLY resources tied to their `users.cinema_branch_id`. Cross-branch requests fail with `403 Forbidden`.

### `BR-09` — Idempotent Payment Webhooks
Payment providers may send duplicate webhooks. Each incoming webhook is recorded in `payment_webhooks` with `(provider, external_event_id)` or `payload_hash` uniqueness. Duplicate delivery returns `200 OK` (`already_processed = true`) without re-triggering ticket issuance or notifications.

### `BR-10` — Seat Blocking Rules
`BLOCKED` seats (e.g., broken chairs, VIP reservations, camera placement) are invisible/disabled for selection in the Flutter app and cannot be held by customers. Admins can unblock a `BLOCKED` seat back to `AVAILABLE` only if no booking exists for it.

### `BR-11` — Promotion Eligibility Rules
A promotion code is valid only when:
- `is_active = 1`, `now_utc` is between `starts_at` and `ends_at`
- Total `used_count < max_total_uses` (if set)
- User's `promotion_usages` count `< max_uses_per_user`
- Booking `subtotal_usd >= min_order_amount_usd`
- Discount cannot make `final_amount < 0` (capped at subtotal).

---

## 2. Entity State Machines

### 2.1 `showtime_seats.status`
```mermaid
stateDiagram-v2
    [*] --> AVAILABLE : Showtime initialized
    AVAILABLE --> HELD : Customer creates Seat Hold (FOR UPDATE)
    HELD --> AVAILABLE : Hold expires / User cancels hold / Payment fails
    HELD --> BOOKED : Payment verified (PAID)
    AVAILABLE --> BLOCKED : Admin blocks seat
    BLOCKED --> AVAILABLE : Admin unblocks seat
    BOOKED --> AVAILABLE : Admin/Cashier processes full Refund
```

### 2.2 `bookings.status`
```mermaid
stateDiagram-v2
    [*] --> PENDING : Checkout initiated from active Seat Hold
    PENDING --> CONFIRMED : Payment verified (PAID)
    PENDING --> EXPIRED : Hold timer elapsed before payment
    PENDING --> CANCELLED : Customer cancels unpaid booking
    CONFIRMED --> REFUNDED : Authorized Cashier/Admin refund
```

### 2.3 `payments.status`
```mermaid
stateDiagram-v2
    [*] --> INITIATED : Payment record created
    INITIATED --> PENDING : Dynamic KHQR generated
    PENDING --> PAID : Provider API / Webhook verified
    PENDING --> FAILED : Provider declined / error
    PENDING --> EXPIRED : KHQR / Hold expired
    PENDING --> CANCELLED : Customer cancelled checkout
    PAID --> REFUNDED : Refund completed with Audit Log
```

### 2.4 `tickets.status`
```mermaid
stateDiagram-v2
    [*] --> ACTIVE : Booking CONFIRMED
    ACTIVE --> USED : Staff scans QR at branch entry (Atomic FOR UPDATE)
    ACTIVE --> VOID : Booking refunded / Admin voids ticket
    ACTIVE --> EXPIRED : Showtime ended + grace period elapsed without scan
```

---

## 3. Core Use Cases

### `UC-01`: Customer Registration & Login
- **Actor:** Customer
- **Preconditions:** Valid email/phone not yet registered.
- **Main Flow:**
  1. Customer submits registration details (`name`, `email`, `phone`, `password`).
  2. Backend validates input, hashes password, assigns `customer` role, issues Sanctum token.
  3. Flutter securely stores token and registers FCM token.
- **Exceptions:** Duplicate email/phone returns `422 Unprocessable Entity`.

### `UC-02`: Browse Movies, Select Branch & Showtime
- **Actor:** Customer
- **Main Flow:**
  1. Customer views `NOW_SHOWING` and `COMING_SOON` movies on Home.
  2. Customer opens Movie Details, picks a `cinema_branch`, picks a date (in `Asia/Phnom_Penh`), and selects a future showtime.
  3. App fetches seat map (`GET /api/v1/showtimes/{id}/seats`) returning grid metadata, seat tiers (`STANDARD`, `VIP`, `COUPLE`), prices, and statuses.

### `UC-03`: Seat Hold & Concurrency Conflict Handling
- **Actor:** Customer (up to `N` concurrent customers)
- **Main Flow:**
  1. Customer taps seats (e.g., `D5`, `D6`) and presses **Continue**.
  2. App calls `POST /api/v1/bookings/holds` with `showtime_id` and `seat_ids`.
  3. Backend opens DB transaction, queries `showtime_seats` with `ORDER BY id ASC FOR UPDATE` (consistent lock ordering prevents deadlocks).
  4. All requested seats are `AVAILABLE` and `showtime.starts_at > now_utc`.
  5. Backend releases any prior `ACTIVE` hold held by the same user for this showtime, marks selected seats `HELD`, creates `seat_holds` (`expires_at = now + 300s`), commits, and broadcasts seat update event.
  6. App navigates to Booking Summary with live countdown timer (`05:00`).
- **Alternate Flow (Concurrency Collision):**
  - If Customer B requests `D5` 50ms after Customer A commits (or waits on row lock), Customer B sees `D5` status is `HELD`. Transaction rolls back and returns `409 Conflict` listing `["D5"]`. App displays "Seat already reserved" banner and refreshes seat map.

### `UC-04`: Checkout, Promotion & Dynamic KHQR Payment
- **Actor:** Customer
- **Preconditions:** Active, unexpired `seat_hold`.
- **Main Flow:**
  1. Customer optionally enters a promo code and selects payment currency (`USD` or `KHR`).
  2. App sends `POST /api/v1/bookings` with `hold_uuid`, `promo_code`, and `currency`.
  3. Backend validates hold ownership & expiration inside DB transaction, calculates exact pricing & promo discount, creates `PENDING` booking + `booking_seats` + `payments` record, and invokes `PaymentGatewayInterface::createQrCharge()`.
  4. App renders the Dynamic KHQR code and begins status polling (plus listens to WebSocket/FCM).
  5. In Sandbox mode, developer/tester or Sandbox UI triggers `POST /api/v1/payments/{id}/sandbox-simulate` (disabled when `APP_ENV=production` / `PAYMENT_MODE=production`), or provider sends signed webhook to `POST /api/v1/webhooks/payments/bakong`.
  6. Backend verifies signature/reference/amount/currency atomically, sets `payment = PAID`, `booking = CONFIRMED`, `showtime_seats = BOOKED`, consumes `seat_hold`, generates `tickets` row (`SHA-256` token hash), logs `audit_logs` if promo applied, and dispatches FCM confirmation notification.

### `UC-05`: Hold Expiration & Payment Failure Recovery
- **Actor:** System Scheduler / Customer
- **Main Flow:**
  1. Customer closes app during checkout or fails to pay within 5 minutes.
  2. `ReleaseExpiredSeatHoldsJob` (runs every minute) selects expired `seat_holds`, transitions seats `HELD -> AVAILABLE` (only if not `BOOKED`), marks `seat_holds.status = EXPIRED`, marks associated `PENDING` bookings `EXPIRED`, marks `PENDING` payments `EXPIRED`, and broadcasts seat release.
  3. If customer returns to app before job runs, checkout endpoints immediately inspect `expires_at` and return `410 Gone` / `BOOKING_EXPIRED` while unlocking seats.

### `UC-06`: Staff QR Ticket Validation & Check-In
- **Actor:** Ticket Staff
- **Preconditions:** Authenticated as `ticket_staff` (assigned to Branch A) or `cinema_admin`/`super_admin`.
- **Main Flow:**
  1. Staff scans customer's QR code using Angular Staff Scanner.
  2. Angular calls `POST /api/v1/staff/tickets/validate` with raw QR token.
  3. Backend computes `SHA-256(token)`, acquires `SELECT ... FOR UPDATE` on matching `tickets` row, checks branch match, `CONFIRMED` booking, `ACTIVE` status, and showtime window.
  4. Backend updates `tickets.status = USED`, `checked_in_at = UTC_NOW()`, `checked_in_by = staff.id`, inserts `ticket_scans(result = 'SUCCESS')`, commits, and returns customer name, movie, theater, and seat labels (`D5, D6`).
- **Exception Flows:**
  - Already scanned: inserts `ticket_scans(result = 'ALREADY_USED')`, returns `409 Conflict` with original scan time.
  - Wrong branch: inserts `ticket_scans(result = 'WRONG_BRANCH')`, returns `403 Forbidden`.
  - Unpaid/Void/Fake token: inserts `ticket_scans(result = 'INVALID' | 'VOID')`, returns `404` or `422`.

### `UC-07`: Admin Branch, Theater, Showtime & Seat Blocking Management
- **Actor:** Cinema Admin (Branch-scoped) / Super Admin
- **Main Flow:**
  1. Admin creates theater grid (`rows = 10, cols = 14`), assigns `STANDARD`, `VIP`, and `COUPLE` seats.
  2. Admin schedules showtime; backend checks no overlap in that theater and generates `showtime_seats`.
  3. Admin optionally blocks specific seats (`AVAILABLE -> BLOCKED`) for maintenance or VIP hold; `audit_logs` captures action.

### `UC-08`: Cashier Payment Reconciliation & Refund
- **Actor:** Cashier / Super Admin
- **Main Flow:**
  1. Cashier views pending or disputed payments within their assigned branch.
  2. To refund a `PAID` payment, Cashier submits refund request with mandatory `reason`.
  3. Backend validates authorization, creates immutable refund record / updates `payments.status = REFUNDED`, updates `bookings.status = REFUNDED`, voids active `tickets`, releases future `showtime_seats` back to `AVAILABLE` (if before showtime), and writes `audit_logs`.

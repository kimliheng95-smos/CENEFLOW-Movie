# CINEFLOW — Test Plan & Quality Gate

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Methodology:** Continuous module-level verification (every API module must pass tests before advancing to the next module).

---

## 1. Testing Categories (Phase 11.1)

| Category | Framework / Tooling | Scope & Target |
| :--- | :--- | :--- |
| **Unit Testing** | PHPUnit / Pest (Laravel), `flutter_test`, Jasmine/Karma or Jest (Angular) | Price calculations (`USD`/`KHR` rounding), promo discount math, QR token hashing, KHQR payload builder, date/timezone helpers |
| **API Testing** | Laravel Feature Tests (`RefreshDatabase` / MySQL transaction tests) | Request validation (`422`), Sanctum auth (`401`), RBAC & branch scoping (`403`), response envelope schema |
| **Integration Testing** | Laravel + Real MySQL InnoDB (`FOR UPDATE` concurrency tests) | End-to-end DB transactions across `seat_holds → bookings → payments → tickets → ticket_scans` |
| **Widget Testing** | `flutter_test` | Seat map tier rendering, countdown timer expiration UI, all 9 UI states (Loading/Empty/Offline/409/Expired) |
| **Angular Testing** | Angular TestBed | Role-based route guards, seat layout grid builder, QR scanner result state handling, HTTP error interceptors |
| **E2E Testing** | Integration Flow / Flutter Integration / Playwright | Customer booking journey through sandbox KHQR confirmation and Staff QR check-in |
| **Security Testing** | Automated Feature Tests + Manual Checklist | Cross-branch IDOR (`cinema_admin` Branch A targeting Branch B), fake webhook signatures, sandbox disabled in production, token replay |
| **Load & Concurrency Testing** | Parallel HTTP worker script / k6 / PHP concurrent processes | Concurrent seat holds on identical seats, high-volume showtime queries (`EXPLAIN` verification) |
| **Payment Testing** | Sandbox Simulator + Mocked Bakong API responses | Paid, failed, cancelled, expired, duplicate webhook callback, amount mismatch rejection |
| **Recovery Testing** | Process/Job fault simulation | Hold cleanup after app kill, server restart reconciliation, MySQL backup & restore dry-run |

---

## 2. Critical Test Scenarios Matrix (Phase 11.2)

Every scenario below MUST have automated tests (or reproducible automated load/chaos verification scripts) before Stage 7 sign-off:

| ID | Critical Scenario | Setup / Simulation | Mandatory Expected Outcome |
| :--- | :--- | :--- | :--- |
| **CT-01** | **10 customers hold the same seat concurrently** | Fire 10 parallel `POST /api/v1/bookings/holds` requests targeting `seat_id = D5` on `showtime_id = 1` | Exactly **1** request succeeds (`201 Created`); **9** fail with `409 SEAT_ALREADY_RESERVED`. `showtime_seats` has `1` `HELD` row; `seat_holds` has `1` `ACTIVE` row. |
| **CT-02** | **Customer closes app during checkout** | Customer creates hold & `PENDING` booking, then abandons app for `> 300s` | `ReleaseExpiredSeatHoldsJob` transitions `seat_hold -> EXPIRED`, `booking -> EXPIRED`, `payment -> EXPIRED`, and returns `showtime_seats -> AVAILABLE`. |
| **CT-03** | **Internet drops during payment** | Customer submits `POST /api/v1/bookings` with `Idempotency-Key` twice due to timeout, or polls payment status after reconnect | Only **1** booking and **1** payment exist (`Idempotency-Key` returns cached booking); polling reflects authoritative DB/provider state. |
| **CT-04** | **Provider sends duplicate webhook twice** | Replay identical `POST /api/v1/webhooks/payments/bakong` payload (same `external_event_id`) concurrently/sequentially | First webhook transitions booking `CONFIRMED` and issues **1** `tickets` row; second returns `200 OK` (`IGNORED_DUPLICATE`) with zero duplicate tickets/notifications. |
| **CT-05** | **Payment succeeds right as server crashes** | Provider settles KHQR charge (`PAID`), webhook fails mid-flight or never arrives | Payment status query / reconciliation job calls `queryTransactionStatus()`, detects provider `PAID`, confirms booking, and issues ticket cleanly. |
| **CT-06** | **Seat hold expires before payment completes** | Hold TTL passes (`expires_at < UTC_NOW()`); customer tries checkout or provider webhook arrives late | Checkout returns `410 HOLD_EXPIRED`; late payment flagged for cashier reconciliation/refund rather than silently double-selling released seat. |
| **CT-07** | **Booking seat already booked/blocked by another user** | User B submits hold for `BOOKED` or `BLOCKED` seat | Transaction rolls back immediately and returns `409 SEAT_ALREADY_RESERVED`. |
| **CT-08** | **QR Ticket scanned twice (simultaneous or sequential)** | Two staff devices scan the same QR payload concurrently | First `SELECT ... FOR UPDATE` succeeds (`200`, `status = USED`, `ticket_scans = SUCCESS`); second returns `409 TICKET_ALREADY_USED` (`ticket_scans = ALREADY_USED`). |
| **CT-09** | **Branch Admin accesses another branch** | `cinema_admin` for Branch 1 requests Branch 2 theaters, showtimes, bookings, or ticket validation | Blocked by policy/middleware with `403 BRANCH_FORBIDDEN`; Branch 2 records untouched. |
| **CT-10** | **High-volume DB & slow query protection** | Seed `100,000+` `showtime_seats` and `50,000+` `bookings`; run listing & availability queries | All hot queries use composite indexes (`EXPLAIN` shows `ref`/`range`, zero full table scans on core lookups); p95 `< 300ms`. |

---

## 3. Module Definition of Done (Phase 11.3)

A module (Auth, Users, Cinemas, Movies, Showtimes, Bookings, Payments, Tickets, Staff, Admin) is **NOT complete** until all 8 gates pass:
1. Feature behaves accurately per SRS & Business Rules.
2. Input validation rejects malformed/unauthorized values cleanly.
3. Standardized error handling covers all domain failure codes.
4. RBAC & branch-isolation tests verify positive and negative permissions.
5. Automated Unit + Feature/Integration tests pass without skipped assertions.
6. `API_DOCUMENTATION.md` matches implemented routes and payloads.
7. Zero critical or data-integrity bugs remain.
8. Code review passes clean architecture & modular monolith boundaries.

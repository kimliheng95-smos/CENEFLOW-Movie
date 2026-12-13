# CINEFLOW — Software Requirements Specification (SRS)

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Status:** Draft for Review & Approval (Gate before Stage 2 Development)
- **Date:** 2026-12-12

---

## 1. Introduction

### 1.1 Purpose
This Software Requirements Specification (SRS) defines the functional requirements, non-functional requirements, user roles, RBAC permissions, and system constraints for **CINEFLOW**, a complete cinema ticket booking, payment verification, QR e-ticketing, and cinema operations platform.

### 1.2 Scope & Operating Model
- **Cinema Model:** Single cinema brand operating **multiple cinema branches** (`cinemas` + `cinema_branches`), each containing one or more **theaters** (`theaters`) with configurable seat layouts supporting **`STANDARD`**, **`VIP`**, and **`COUPLE`** seat tiers.
- **System Components:**
  1. **Laravel Backend API (`/api/v1`)** — Modular Monolith serving as the single source of truth for authentication, RBAC, seat locking, booking transactions, payment verification, QR ticket validation, notifications, and reporting.
  2. **Flutter Customer Mobile App (`Android` / `iOS`)** — Customer discovery, interactive seat selection, 5-minute timed checkout, Bakong KHQR payment, offline-accessible QR E-Tickets, and push notifications.
  3. **Angular Admin & Staff Dashboard** — Operations portal for branch, theater/seat layout, movie, showtime, booking, payment, promotion, staff, audit log, and revenue reporting, plus Staff QR ticket validation.
- **Currency & Timezone Standard:**
  - Dual currency checkout & reporting in **`USD`** and **`KHR`**.
  - All server and database timestamps are persisted in **UTC** and formatted to **`Asia/Phnom_Penh` (`UTC+7`)** at client presentation layers.

### 1.3 Definitions & Acronyms
| Term | Definition |
| :--- | :--- |
| **KHQR** | Cambodia's standardized QR payment specification (National Bank of Cambodia / Bakong) |
| **Hold** | Temporary 5-minute exclusive lock on one or more seats for a customer preparing to check out |
| **RBAC** | Role-Based Access Control |
| **E-Ticket** | Digital ticket issued after verified payment, identified by a cryptographically random opaque token hashed (`SHA-256`) in storage |
| **Branch Scope** | Isolation rule restricting branch staff and Cinema Admins to data belonging strictly to their assigned `cinema_branch_id` |

---

## 2. User Roles & RBAC Matrix

### 2.1 Role Definitions

| Role Slug | Display Name | Scope | Core Responsibility |
| :--- | :--- | :--- | :--- |
| `customer` | Customer | Self-owned data | Browse movies, view showtimes, hold/book seats, pay via KHQR, view QR E-Tickets, manage profile & booking history |
| `super_admin` | Super Admin | Global (all branches) | Full platform administration: cinemas, branches, global movies, roles/permissions, system settings, financial reports, audit logs |
| `cinema_admin` | Cinema Admin | Assigned `cinema_branch_id` | Manage assigned branch profile, theaters, seat layouts, branch showtimes, branch bookings, branch staff, and branch reports |
| `movie_manager` | Movie Manager | Global catalog | Create, update, archive movies, genres, trailers, age ratings, and release status (`COMING_SOON`, `NOW_SHOWING`, `ENDED`) |
| `booking_manager` | Booking Manager | Global or assigned branch | Monitor bookings and active seat holds, assist customers, release expired/stuck holds, authorize cancellations per policy |
| `cashier` | Cashier | Assigned `cinema_branch_id` (or global) | Review payment transactions, verify sandbox/manual reconciliations, process authorized refunds with mandatory audit trail |
| `ticket_staff` | Ticket Staff | Assigned `cinema_branch_id` | Scan and validate customer QR E-Tickets at theater entry, mark tickets `USED` atomically, inspect ticket scan errors |

### 2.2 Permission Matrix

| Permission Key | Customer | Ticket Staff | Cashier | Booking Mgr | Movie Mgr | Cinema Admin | Super Admin |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `movies.view` | Yes | Yes | Yes | Yes | Yes | Yes | Yes |
| `movies.manage` | — | — | — | — | Yes | — | Yes |
| `branches.view` | Yes | Assigned | Assigned | Assigned | Yes | Assigned | All |
| `branches.manage` | — | — | — | — | — | Assigned | All |
| `theaters.manage` | — | — | — | — | — | Assigned | All |
| `seats.block` | — | — | — | Assigned | — | Assigned | All |
| `showtimes.view` | Yes | Assigned | Assigned | Assigned | Yes | Assigned | All |
| `showtimes.manage` | — | — | — | — | — | Assigned | All |
| `bookings.create` | Yes | — | — | — | — | — | — |
| `bookings.view_own` | Yes | — | — | — | — | — | — |
| `bookings.manage` | — | — | — | Assigned/All | — | Assigned | All |
| `payments.initiate` | Yes (own) | — | — | — | — | — | — |
| `payments.view` | Own | — | Assigned/All | Assigned/All | — | Assigned | All |
| `payments.reconcile` | — | — | Assigned/All | — | — | Assigned | All |
| `payments.refund` | — | — | Assigned/All | — | — | Assigned | All |
| `tickets.view_own` | Yes | — | — | — | — | — | — |
| `tickets.validate` | — | Assigned | — | — | — | Assigned | All |
| `promotions.manage` | — | — | — | — | — | Assigned | All |
| `staff.manage` | — | — | — | — | — | Assigned (branch staff) | All |
| `reports.view` | — | — | Branch | Branch | — | Assigned | All |
| `audit_logs.view` | — | — | — | — | — | Assigned (scoped) | All |
| `settings.manage` | — | — | — | — | — | — | Yes |

> **Strict Invariant:** A branch-scoped role (`Cinema Admin`, `Ticket Staff`, or branch-bound `Cashier`/`Booking Manager`) receiving a resource belonging to another `cinema_branch_id` MUST receive `403 Forbidden`, and the denied attempt is logged.

---

## 3. Functional Requirements

### 3.1 Authentication & User Profile (`FR-AUTH`, `FR-USER`)
- **FR-AUTH-01:** Customers can register with name, email or phone number, and password; passwords must be hashed via Bcrypt/Argon2id.
- **FR-AUTH-02:** Users authenticate via Laravel Sanctum personal access tokens; tokens carry role and device context.
- **FR-AUTH-03:** Users can log out (revoking current token) or revoke all active sessions.
- **FR-AUTH-04:** Customers can view and update their profile (`full_name`, `phone`, `preferred_language`, `avatar_url`) and register/unregister Firebase FCM device tokens.
- **FR-USER-01:** Super Admins and Cinema Admins (within their branch) can create staff accounts and assign roles/branch bindings.

### 3.2 Cinema, Theater & Seat Management (`FR-CINEMA`, `FR-THEATER`)
- **FR-CINEMA-01:** System supports one parent Cinema record and multiple `cinema_branches` with address, city, coordinates, timezone (`Asia/Phnom_Penh`), contact info, and active status.
- **FR-THEATER-01:** Each branch contains multiple `theaters` (screens) with screen format metadata (`2D`, `3D`, `IMAX`, `VIP Hall`) and grid dimensions (`total_rows`, `total_cols`).
- **FR-THEATER-02:** Seats inside a theater are defined with `row_label`, `seat_number`, visual `row_index` & `col_index`, and `seat_type` (`STANDARD`, `VIP`, `COUPLE`), plus surcharge/multiplier pricing rules.
- **FR-THEATER-03:** Admins can mark physical seats inactive (maintenance) or block specific `showtime_seats` (`BLOCKED`) for a specific screening.

### 3.3 Movie & Genre Catalog (`FR-MOVIE`)
- **FR-MOVIE-01:** Movies store title, localized title (optional Khmer/English), synopsis, duration in minutes, age rating (`G`, `PG`, `PG-13`, `NC-17`), release date, poster URL, trailer URL, and screening status (`COMING_SOON`, `NOW_SHOWING`, `ENDED`).
- **FR-MOVIE-02:** Movies map many-to-many to `genres`.
- **FR-MOVIE-03:** Customers can filter movies by status, genre, branch availability, and search query.

### 3.4 Showtime Scheduling & Seat Availability (`FR-SHOWTIME`)
- **FR-SHOWTIME-01:** Admins schedule showtimes linking `(movie_id, theater_id, starts_at_utc, ends_at_utc, base_price_usd, currency)`.
- **FR-SHOWTIME-02:** The backend MUST reject overlapping showtimes in the same theater (accounting for movie runtime + cleaning buffer).
- **FR-SHOWTIME-03:** Upon showtime creation (or initialization), `showtime_seats` rows are provisioned for every active seat in that theater with initial status `AVAILABLE` and locked-in base/tier prices.
- **FR-SHOWTIME-04:** Seat availability endpoint returns authoritative live state (`AVAILABLE`, `HELD`, `BOOKED`, `BLOCKED`) and seat pricing per seat tier (`STANDARD`, `VIP`, `COUPLE`).

### 3.5 Seat Hold & Booking Engine (`FR-BOOKING`)
- **FR-BOOKING-01:** Customers select 1 to `max_seats_per_booking` (default `8`, configurable in `settings`) `AVAILABLE` seats for a future showtime (`now_utc < starts_at`).
- **FR-BOOKING-02:** Backend creates a transactional `seat_hold` expiring in **5 minutes (`300s`)** using `SELECT ... FOR UPDATE` on `showtime_seats`, transitioning selected seats `AVAILABLE -> HELD`.
- **FR-BOOKING-03:** If any requested seat is `HELD`, `BOOKED`, or `BLOCKED`, the entire hold request fails atomically with `409 Conflict`, returning the unavailable seat codes.
- **FR-BOOKING-04:** Customer confirms checkout from an active, unexpired hold, creating a `PENDING` booking (`bookings` + `booking_seats`) and server-calculated subtotal, promotion discount, and final payable amount in `USD` or `KHR`.
- **FR-BOOKING-05:** Automated scheduler/job releases expired `seat_holds`, cancels unpaid `PENDING` bookings past expiration, and returns seats `HELD -> AVAILABLE` (plus broadcasts update).

### 3.6 Payment Processing & Verification (`FR-PAYMENT`)
- **FR-PAYMENT-01:** Payment Gateway Adapter supports **Bakong KHQR** and a **Sandbox Payment Simulator** supporting both **`USD`** and **`KHR`**.
- **FR-PAYMENT-02:** Initiating payment generates a Dynamic KHQR payload (with amount, currency, merchant info, bill number, expiration timestamp) and persists a `payments` record (`PENDING`).
- **FR-PAYMENT-03:** Booking confirmation happens **exclusively** after backend verifies payment via Provider Query API or signed Webhook callback (matching reference, amount, currency, and non-duplicate transaction).
- **FR-PAYMENT-04:** Duplicate webhook callbacks are safely deduplicated via `payment_webhooks` and idempotency keys without altering an already `PAID` payment.
- **FR-PAYMENT-05:** Verified payment transitions `bookings.status = CONFIRMED`, `showtime_seats.status = BOOKED`, triggers E-Ticket generation, and sends push notification.
- **FR-PAYMENT-06:** Cashiers/Admins cannot alter confirmed payment amounts/references; refunds or manual reconciliations create explicit audit log entries.

### 3.7 E-Ticket Generation & QR Check-in (`FR-TICKET`)
- **FR-TICKET-01:** Upon booking confirmation, backend generates ticket(s) (per booking or per seat — CINEFLOW generates **1 Ticket per Booking** listing all assigned seats, or configurable per-seat; default: **1 Ticket per Booking** with embedded seat list and unique `ticket_code` + `SHA-256` token hash).
- **FR-TICKET-02:** Customer app displays the QR payload and caches confirmed E-Tickets securely for **offline viewing** at the cinema.
- **FR-TICKET-03:** Ticket Staff scans QR via Angular Staff Scanner; backend validates token hash, branch authorization (`ticket.branch_id == staff.branch_id`), payment confirmation, showtime window, and unused status inside a single DB transaction, atomically setting `status = USED` and recording `ticket_scans`.
- **FR-TICKET-04:** Subsequent scans of the same QR return `409 Conflict` (`TICKET_ALREADY_USED`) with original check-in timestamp and staff identifier.

### 3.8 Promotions, Notifications & Reports (`FR-PROMO`, `FR-NOTIF`, `FR-ADMIN`)
- **FR-PROMO-01:** Admins manage promo codes (`PERCENTAGE` or `FIXED_USD`), validity dates, max redemptions, per-customer limits, and minimum booking subtotal.
- **FR-NOTIF-01:** System stores in-app `notifications` and dispatches Firebase FCM push notifications on booking confirmation, payment failure/expiration, and showtime reminders.
- **FR-ADMIN-01:** Admin Dashboard provides real-time KPIs: ticket sales, gross/net revenue (`USD`/`KHR`), branch occupancy rate, payment method breakdown, and exportable reports.
- **FR-ADMIN-02:** All administrative mutations, role changes, payment reconciliations, refunds, and manual booking overrides write immutable rows to `audit_logs`.

---

## 4. Non-Functional Requirements

| Category | Requirement | Target / Standard |
| :--- | :--- | :--- |
| **Concurrency** | Concurrent seat hold contention (`10+` users targeting same seat) | Zero double bookings (`0%` overlap); atomic `409 Conflict` under MySQL `REPEATABLE READ`/`READ COMMITTED` + `FOR UPDATE` |
| **Performance** | Read endpoints (movies, showtimes, seat map) | `< 300ms` p95 response time under normal load; proper composite indexes |
| **Security** | Auth, passwords, tokens, webhook signatures | Sanctum bearer tokens, Bcrypt/Argon2id, SHA-256 hashed ticket tokens, HMAC webhook verification, rate limiting |
| **Reliability** | Payment/Booking atomicity & idempotency | DB transactions around all booking/payment/check-in state changes; duplicate callback safe |
| **Auditability** | Financial & administrative traceability | 100% of confirmed payment actions, refunds, seat blocks, and role changes logged in `audit_logs` |
| **Timezone Consistency** | Multi-region safety | `UTC` persisted in DB; `Asia/Phnom_Penh` rendered in Flutter & Angular |
| **Offline Resilience** | Mobile customer E-Ticket access | Confirmed QR tickets viewable without internet connection; clear offline state for booking actions |
| **Testability** | Automated quality gates | Feature/Integration tests per API module before advancing stages; concurrency simulation tests |

---

## 5. System Constraints & Technology Stack

- **Backend:** Laravel (PHP 8.2+), MySQL 8.0+, Laravel Sanctum, Modular Monolith under `app/Modules/`
- **Local Infrastructure Profile:** XAMPP PHP / MySQL 8+ / Composer; `CACHE_STORE=database`, `QUEUE_CONNECTION=database` locally; `Redis` + `Laravel Reverb` configured via `.env` for Staging/Production
- **Mobile App:** Flutter (Dart), GetX, Dio, `flutter_secure_storage`, `qr_flutter`, Firebase Cloud Messaging (`firebase_messaging`)
- **Admin Web:** Angular (TypeScript), Standalone/Modular Architecture, Tailwind/Angular Material or custom Cinema Dark UI, QR camera/scanner integration
- **Payment Integration:** Adapter interface (`PaymentGatewayInterface`) with `BakongKhqrGateway` and `SandboxPaymentGateway`

---

## 6. Stage 1 Approval Gate

Per Phase 1.3 completion criteria, all documents in `documentation/` and `database/schema.sql` must be reviewed and approved before scaffolding Laravel (`Stage 2`).

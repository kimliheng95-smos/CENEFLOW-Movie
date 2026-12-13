# CINEFLOW — Database ERD & Schema Design

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Database Engine:** MySQL 8.0+ (`InnoDB`, `utf8mb4_unicode_ci`)
- **Timestamp Standard:** All `TIMESTAMP` columns persisted in **UTC**; converted to `Asia/Phnom_Penh` (`UTC+7`) at UI presentation layers.
- **DDL Source:** [database/schema.sql](../database/schema.sql)

---

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
    users ||--o{ role_user : has
    roles ||--o{ role_user : assigned_to
    roles ||--o{ permission_role : grants
    permissions ||--o{ permission_role : included_in
    cinema_branches ||--o{ users : scopes_staff
    users ||--o{ device_tokens : registers

    cinemas ||--o{ cinema_branches : operates
    cinema_branches ||--o{ theaters : contains
    theaters ||--o{ seats : layouts
    theaters ||--o{ showtimes : hosts

    movies ||--o{ movie_genres : categorized_by
    genres ||--o{ movie_genres : tags
    movies ||--o{ showtimes : screens

    showtimes ||--o{ showtime_seats : provisions
    seats ||--o{ showtime_seats : mapped_to

    users ||--o{ seat_holds : creates
    showtimes ||--o{ seat_holds : locks_for
    users ||--o{ bookings : places
    showtimes ||--o{ bookings : reserved_in
    seat_holds ||--o| bookings : converts_to

    bookings ||--o{ booking_seats : includes
    seats ||--o{ booking_seats : allocated_to
    showtimes ||--o{ booking_seats : prevents_double_sale

    bookings ||--o{ payments : settled_by
    payments ||--o{ payment_webhooks : verified_by

    bookings ||--o{ tickets : issues
    tickets ||--o{ ticket_scans : audited_by
    users ||--o{ ticket_scans : scanned_by

    promotions ||--o{ promotion_usages : tracks
    bookings ||--o{ promotion_usages : applies_to
    users ||--o{ promotion_usages : redeemed_by

    users ||--o{ notifications : receives
    users ||--o{ audit_logs : performs
```

---

## 2. Module-by-Module Table Specification

### 2.1 Identity & RBAC Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `users` | Customers and internal staff accounts | `id` PK, `uuid` UNIQUE, `branch_id` FK nullable (branch isolation), `full_name`, `email` UNIQUE, `phone` UNIQUE nullable, `password`, `language`, `status` ENUM(`ACTIVE`,`SUSPENDED`), `deleted_at` |
| `roles` | System RBAC roles (7 core roles) | `id` PK, `slug` UNIQUE (`customer`, `super_admin`, `cinema_admin`, `movie_manager`, `booking_manager`, `cashier`, `ticket_staff`), `name`, `is_branch_only` |
| `permissions` | Granular permission keys | `id` PK, `slug` UNIQUE (`bookings.manage`, `tickets.validate`, etc.), `module`, `description` |
| `role_user` | Many-to-many user-role link | `id` PK, `user_id` FK, `role_id` FK, `UNIQUE (user_id, role_id)` |
| `permission_role` | Many-to-many role-permission link | `permission_id` FK, `role_id` FK, `PRIMARY KEY (permission_id, role_id)` |
| `personal_access_tokens` | Laravel Sanctum API tokens | Standard Sanctum token table (`tokenable_type`, `tokenable_id`, `token` UNIQUE) |
| `device_tokens` | Firebase FCM tokens per user device | `id` PK, `user_id` FK, `platform` ENUM(`ANDROID`,`IOS`,`WEB`), `fcm_token`, `token_hash` UNIQUE, `last_seen_at` |

### 2.2 Cinema & Theater Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `cinemas` | Cinema brand root record (single brand with multi-branch) | `id` PK, `code` UNIQUE, `name`, `support_email`, `support_phone`, `deleted_at` |
| `cinema_branches` | Physical cinema locations | `id` PK, `cinema_id` FK, `code` UNIQUE, `name`, `city`, `address`, `latitude`, `longitude`, `timezone` (default `Asia/Phnom_Penh`), `opening_hours` JSON nullable, `is_active`, `deleted_at` |
| `theaters` | Screening halls inside each branch | `id` PK, `branch_id` FK, `name`, `screen_type` ENUM(`2D`,`3D`,`IMAX`,`VIP_HALL`), `total_rows`, `total_cols`, `is_active`, `UNIQUE (branch_id, name)`, `deleted_at` |
| `seats` | Physical seat layout grid per theater | `id` PK, `theater_id` FK, `row_label`, `seat_number`, `seat_code` (`A1`), `row_index`, `col_index`, `seat_type` ENUM(`STANDARD`,`VIP`,`COUPLE`), `price_multiplier` DECIMAL(5,2), `extra_price_usd` DECIMAL(8,2), `is_active`, `UNIQUE (theater_id, seat_code)`, `UNIQUE (theater_id, row_index, col_index)`, `deleted_at` |

### 2.3 Movie Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `movies` | Movie catalog & metadata | `id` PK, `slug` UNIQUE, `title`, `title_km`, `description`, `duration_minutes`, `age_rating`, `language`, `subtitle`, `release_date`, `poster_url`, `backdrop_url`, `trailer_url`, `status` ENUM(`COMING_SOON`,`NOW_SHOWING`,`ENDED`), `deleted_at` |
| `genres` | Movie genres | `id` PK, `slug` UNIQUE, `name`, `name_km` |
| `movie_genres` | Movie-to-genre pivot | `movie_id` FK, `genre_id` FK, `PRIMARY KEY (movie_id, genre_id)` |

### 2.4 Schedule Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `showtimes` | Scheduled screenings | `id` PK, `movie_id` FK, `theater_id` FK, `branch_id` FK (for fast branch filtering & scoped security), `starts_at` TIMESTAMP (UTC), `ends_at` TIMESTAMP (UTC), `base_price_usd` DECIMAL(10,2), `status` ENUM(`SCHEDULED`,`ON_SALE`,`CANCELLED`,`COMPLETED`), `INDEX (branch_id, starts_at)`, `INDEX (movie_id, starts_at)`, `deleted_at` |
| `showtime_seats` | Per-showtime live seat inventory & lock targets | `id` PK, `showtime_id` FK, `seat_id` FK, `seat_type`, `price_usd` DECIMAL(10,2), `status` ENUM(`AVAILABLE`,`HELD`,`BOOKED`,`BLOCKED`), `held_by` FK nullable, `held_until` TIMESTAMP nullable, `version` INT UNSIGNED, `UNIQUE (showtime_id, seat_id)`, `INDEX (showtime_id, status)` |

### 2.5 Booking Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `seat_holds` | Temporary 5-minute seat reservations | `id` PK, `uuid` CHAR(36) UNIQUE, `user_id` FK, `showtime_id` FK, `seat_ids` JSON, `status` ENUM(`ACTIVE`,`CONVERTED`,`EXPIRED`,`RELEASED`), `expires_at` TIMESTAMP, `INDEX (status, expires_at)` |
| `bookings` | Customer ticket orders | `id` PK, `booking_code` UNIQUE (`CF-YYYYMMDD-XXXXXX`), `user_id` FK, `showtime_id` FK, `branch_id` FK, `seat_hold_id` FK nullable, `promotion_id` FK nullable, `seat_count`, `subtotal_usd`, `discount_usd`, `total_usd`, `status` ENUM(`PENDING`,`CONFIRMED`,`CANCELLED`,`EXPIRED`,`REFUNDED`), `expires_at` TIMESTAMP nullable, `confirmed_at` TIMESTAMP nullable, `cancel_reason` nullable, `deleted_at` |
| `booking_seats` | Line items linking bookings to seats with DB double-booking invariant | `id` PK, `booking_id` FK, `showtime_id` FK, `seat_id` FK, `seat_code`, `seat_type`, `price_usd`, `status` ENUM(`PENDING`,`CONFIRMED`,`CANCELLED`,`EXPIRED`,`REFUNDED`), **`active_lock` VIRTUAL GENERATED (`IF(status IN ('PENDING','CONFIRMED'), 1, NULL)`)**, **`UNIQUE (showtime_id, seat_id, active_lock)`** |

> **Why `active_lock` virtual unique index matters:** In MySQL 8+, `NULL` values never conflict inside a `UNIQUE` index, whereas two rows with the same `(showtime_id, seat_id, 1)` are rejected by InnoDB with `Duplicate entry (1062)`. Cancelled or expired seats remain in history while keeping active seats strictly mutually exclusive.

### 2.6 Payment Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `payments` | Payment attempts, KHQR payloads, and verified settlement | `id` PK, `uuid` CHAR(36) UNIQUE, `booking_id` FK, `user_id` FK, `branch_id` FK, `provider` ENUM(`BAKONG_KHQR`,`SANDBOX`), `currency` ENUM(`USD`,`KHR`), `amount` DECIMAL(12,2), `exchange_rate` DECIMAL(10,2), `amount_usd` DECIMAL(10,2), `request_key` UNIQUE, `transaction_ref` UNIQUE nullable, `khqr_payload` TEXT nullable, `khqr_md5` VARCHAR(64) nullable, `status` ENUM(`INITIATED`,`PENDING`,`PAID`,`FAILED`,`EXPIRED`,`CANCELLED`,`REFUNDED`), `expires_at` TIMESTAMP nullable, `paid_at` TIMESTAMP nullable, `refunded_at` TIMESTAMP nullable, `refund_reason` VARCHAR(255) nullable, `metadata` JSON nullable, `INDEX (booking_id, status)`, `INDEX (khqr_md5)` |
| `payment_webhooks` | Raw inbound payment callbacks for audit & deduplication | `id` PK, `provider` VARCHAR(32), `event_id` VARCHAR(128) nullable, `payload_hash` CHAR(64), `is_verified` TINYINT(1), `status` ENUM(`RECEIVED`,`PROCESSED`,`IGNORED_DUPLICATE`,`FAILED`), `payload` JSON, `headers` JSON nullable, `processed_at` TIMESTAMP nullable, `UNIQUE (provider, event_id)`, `INDEX (payload_hash)` |

### 2.7 Ticket Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `tickets` | Issued QR E-Tickets for confirmed bookings | `id` PK, `ticket_code` UNIQUE (`TKT-XXXXXXXX`), `booking_id` FK UNIQUE (1 QR per booking), `user_id` FK, `showtime_id` FK, `branch_id` FK, `qr_hash` CHAR(64) UNIQUE (`SHA-256`), `qr_token` TEXT nullable, `seat_labels` VARCHAR(255), `status` ENUM(`ACTIVE`,`USED`,`VOID`,`EXPIRED`), `checked_in_at` TIMESTAMP nullable, `created_at` TIMESTAMP, `INDEX (showtime_id, status)` |
| `ticket_scans` | Every QR check-in attempt (valid or rejected) | `id` PK, `ticket_id` FK nullable, `qr_hash` CHAR(64), `scanned_by` FK, `branch_id` FK, `result` ENUM(`SUCCESS`,`ALREADY_USED`,`INVALID`,`VOID`,`EXPIRED`,`UNPAID`,`WRONG_BRANCH`), `device_info` VARCHAR(255) nullable, `scanned_at` TIMESTAMP |

### 2.8 Promotion & System Module
| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `promotions` | Discount codes and campaign rules | `id` PK, `code` UNIQUE, `name`, `discount_type` ENUM(`PERCENTAGE`,`FIXED_USD`), `discount_value` DECIMAL(10,2), `min_order_usd` DECIMAL(10,2), `max_discount_usd` DECIMAL(10,2) nullable, `usage_limit` INT nullable, `limit_per_user` INT DEFAULT 1, `used_count` INT DEFAULT 0, `starts_at` TIMESTAMP, `ends_at` TIMESTAMP, `is_active` TINYINT(1), `deleted_at` |
| `promotion_usages` | Per-booking promo redemptions | `id` PK, `promotion_id` FK, `user_id` FK, `booking_id` FK UNIQUE, `discount_usd` DECIMAL(10,2), `created_at` TIMESTAMP |
| `notifications` | In-app and FCM push history | `id` PK, `user_id` FK, `type`, `title`, `body`, `data` JSON nullable, `channel` ENUM(`IN_APP`,`FCM`,`EMAIL`), `read_at` TIMESTAMP nullable, `created_at` TIMESTAMP |
| `audit_logs` | Immutable security & financial audit trail | `id` PK, `user_id` FK nullable, `branch_id` FK nullable, `action` VARCHAR(100), `target_type` VARCHAR(100), `target_id` BIGINT UNSIGNED nullable, `old_values` JSON nullable, `new_values` JSON nullable, `ip_address` VARCHAR(45) nullable, `user_agent` VARCHAR(512) nullable, `created_at` TIMESTAMP, `INDEX (target_type, target_id)`, `INDEX (user_id, created_at)` |
| `settings` | Runtime configuration (`seat_hold_ttl_seconds`, `usd_to_khr_rate`, etc.) | `id` PK, `key` UNIQUE, `value`, `type` ENUM(`STRING`,`INT`,`DECIMAL`,`BOOL`,`JSON`), `description` |

---

## 3. Indexing & Retention Strategy

1. **Hot Path Queries Covered by Composite Indexes:**
   - Movie showtimes by branch & date: `showtimes(branch_id, starts_at)` and `showtimes(movie_id, starts_at)`.
   - Seat map rendering: `showtime_seats(showtime_id, status)`.
   - Hold expiration reaper job: `seat_holds(status, expires_at)` and `bookings(status, expires_at)`.
   - Staff QR scan lookup: `tickets(qr_hash)` (`UNIQUE`).
   - Payment webhook / KHQR verification lookup: `payments(khqr_md5)` and `payments(transaction_ref)`.
2. **Soft Delete Policy:**
   - Enabled on `users`, `cinemas`, `cinema_branches`, `theaters`, `seats`, `movies`, `showtimes`, `bookings`, `promotions` so historical revenue, tickets, and audit trails remain intact.
   - Financial & security logs (`payments`, `payment_webhooks`, `ticket_scans`, `audit_logs`) are **append-only / non-deletable**.

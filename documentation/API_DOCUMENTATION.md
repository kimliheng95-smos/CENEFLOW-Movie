# CINEFLOW — REST API v1 Documentation

- **Document Version:** `1.0.0`
- **Base Path:** `/api/v1`
- **Format:** JSON (`Accept: application/json`, `Content-Type: application/json`)
- **Authentication:** Bearer Token via Laravel Sanctum (`Authorization: Bearer <token>`)
- **Timestamps:** All inputs/outputs use ISO-8601 **UTC** (`2026-12-12T10:30:00Z`); clients render in `Asia/Phnom_Penh`.

---

## 1. Standard Response Envelope & Error Codes

### 1.1 Success Envelope
```json
{
  "success": true,
  "message": "Seats held successfully.",
  "data": {},
  "meta": {
    "timestamp_utc": "2026-12-12T10:30:00Z",
    "display_timezone": "Asia/Phnom_Penh"
  },
  "request_id": "req_01JF..."
}
```

### 1.2 Error Envelope & Domain Error Codes
```json
{
  "success": false,
  "message": "One or more selected seats are no longer available.",
  "error_code": "SEAT_ALREADY_RESERVED",
  "errors": {
    "unavailable_seats": ["D5"]
  },
  "request_id": "req_01JF..."
}
```

| HTTP Status | `error_code` | Trigger Scenario |
| :--- | :--- | :--- |
| `401` | `UNAUTHENTICATED` / `SESSION_EXPIRED` | Missing, expired, or revoked Sanctum token |
| `403` | `FORBIDDEN` / `BRANCH_FORBIDDEN` | Insufficient RBAC role/permission or cross-branch access |
| `404` | `RESOURCE_NOT_FOUND` | Unknown movie, showtime, booking, or ticket |
| `409` | `SEAT_ALREADY_RESERVED` | Target seat is `HELD`, `BOOKED`, or `BLOCKED` |
| `409` | `TICKET_ALREADY_USED` | QR ticket already checked in (`USED`) |
| `409` | `SHOWTIME_OVERLAP` | Admin attempted overlapping showtime in same theater |
| `410` | `HOLD_EXPIRED` / `BOOKING_EXPIRED` | 5-minute seat hold expired before checkout/payment |
| `422` | `VALIDATION_ERROR` / `SHOWTIME_STARTED` / `PROMO_INVALID` | Invalid payload, past showtime, or invalid promo |
| `429` | `RATE_LIMITED` | Too many auth, hold, or scan attempts |

---

## 2. API Modules (Ordered per Phase 4.3 Development Sequence)

### 2.1 Auth API (Order 1)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/auth/register` | Public | Register customer account + return Sanctum token |
| `POST` | `/api/v1/auth/login` | Public | Authenticate customer or staff; return user + roles + branch |
| `POST` | `/api/v1/auth/logout` | Auth | Revoke current bearer token |
| `POST` | `/api/v1/auth/logout-all` | Auth | Revoke all tokens across devices |
| `GET` | `/api/v1/auth/me` | Auth | Current authenticated user, roles, permissions, branch scope |

### 2.2 User & Notification API (Order 2)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/users/profile` | Auth | Get user profile |
| `PATCH` | `/api/v1/users/profile` | Auth | Update `full_name`, `phone`, `preferred_language`, `avatar_url` |
| `PATCH` | `/api/v1/users/password` | Auth | Change password (verifies current password) |
| `POST` | `/api/v1/users/devices` | Auth | Register/refresh Firebase FCM token (`platform`, `fcm_token`) |
| `DELETE` | `/api/v1/users/devices` | Auth | Unregister FCM token on logout |
| `GET` | `/api/v1/notifications` | Auth | Paginated user notifications |
| `PATCH` | `/api/v1/notifications/{id}/read` | Auth | Mark notification as read |

### 2.3 Cinema API (Order 3)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/cinemas` | Public | Get cinema brand metadata |
| `GET` | `/api/v1/branches` | Public | List active cinema branches (`city`, `movie_id` optional filters) |
| `GET` | `/api/v1/branches/{id}` | Public | Branch detail & theater list |
| `POST` | `/api/v1/admin/branches` | `super_admin` | Create new cinema branch |
| `PATCH` | `/api/v1/admin/branches/{id}` | `super_admin` / scoped `cinema_admin` | Update branch info |

### 2.4 Movie API (Order 4)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/genres` | Public | List genres |
| `GET` | `/api/v1/movies` | Public | Filter by `status`, `genre`, `branch_id`, `search`, paginated |
| `GET` | `/api/v1/movies/{slug}` | Public | Full movie details, genres, trailer URL |
| `POST` | `/api/v1/admin/movies` | `movie_manager` / `super_admin` | Create movie + attach genres |
| `PATCH` | `/api/v1/admin/movies/{id}` | `movie_manager` / `super_admin` | Update movie metadata/status |
| `DELETE` | `/api/v1/admin/movies/{id}` | `movie_manager` / `super_admin` | Soft-delete movie |

### 2.5 Theater API (Order 5)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/theaters` | Staff/Admin | List theaters (branch-scoped for `cinema_admin`) |
| `POST` | `/api/v1/admin/theaters` | `cinema_admin` / `super_admin` | Create theater (`total_rows`, `total_cols`, `screen_type`) |
| `PUT` | `/api/v1/admin/theaters/{id}/seats/layout` | `cinema_admin` / `super_admin` | Bulk save/generate seat grid (`STANDARD`, `VIP`, `COUPLE`) |

### 2.6 Showtime API (Order 6)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/showtimes` | Public | Filter by `movie_id`, `branch_id`, `date` (Phnom Penh calendar date) |
| `GET` | `/api/v1/showtimes/{id}` | Public | Showtime metadata, movie, theater, available seat summary |
| `POST` | `/api/v1/admin/showtimes` | `cinema_admin` / `super_admin` | Schedule showtime (checks overlap + provisions `showtime_seats`) |
| `PATCH` | `/api/v1/admin/showtimes/{id}` | `cinema_admin` / `super_admin` | Update price/status (guards active bookings) |

### 2.7 Seat API (Order 7)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/showtimes/{id}/seats` | Public | Live interactive seat map (`grid`, `seat_type`, `price_usd`, `price_khr`, `status`, `held_by_me`) |
| `POST` | `/api/v1/admin/showtimes/{id}/seats/block` | `cinema_admin` / `booking_manager` / `super_admin` | Block `AVAILABLE` seats (`seat_ids`, `reason`) |
| `POST` | `/api/v1/admin/showtimes/{id}/seats/unblock` | `cinema_admin` / `booking_manager` / `super_admin` | Unblock `BLOCKED` seats |

### 2.8 Booking API (Order 8)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/bookings/holds` | `customer` | Lock seats atomically (`FOR UPDATE`) for 5 minutes |
| `DELETE` | `/api/v1/bookings/holds/{holdUuid}` | `customer` (owner) | Release active hold immediately |
| `POST` | `/api/v1/bookings/validate-promo` | `customer` | Preview promotion discount for a hold |
| `POST` | `/api/v1/bookings` | `customer` | Create `PENDING` booking + `PENDING` KHQR payment (`Idempotency-Key` header) |
| `GET` | `/api/v1/bookings` | `customer` | Customer booking history |
| `GET` | `/api/v1/bookings/{bookingCode}` | `customer` (owner) | Single booking summary, seat list, payment state |
| `POST` | `/api/v1/bookings/{bookingCode}/cancel` | `customer` (owner) | Cancel unpaid `PENDING` booking & release seats |

#### Sample: `POST /api/v1/bookings/holds`
Request:
```json
{
  "showtime_id": 42,
  "seat_ids": [105, 106]
}
```
Response (`201 Created`):
```json
{
  "success": true,
  "message": "Seats held for 5 minutes.",
  "data": {
    "hold_uuid": "9c2e8a40-4d3f-4c9a-b73e-123456789abc",
    "showtime_id": 42,
    "seats": [
      { "seat_id": 105, "seat_code": "D5", "seat_type": "VIP", "price_usd": "8.00" },
      { "seat_id": 106, "seat_code": "D6", "seat_type": "VIP", "price_usd": "8.00" }
    ],
    "subtotal_usd": "16.00",
    "expires_at": "2026-12-12T10:35:00Z",
    "ttl_seconds": 300
  }
}
```

#### Sample: `POST /api/v1/bookings` (Checkout + Dynamic KHQR)
Headers: `Idempotency-Key: chk_9c2e8a40_001`
Request:
```json
{
  "hold_uuid": "9c2e8a40-4d3f-4c9a-b73e-123456789abc",
  "currency": "KHR",
  "promo_code": "OPENING10"
}
```
Response (`201 Created`):
```json
{
  "success": true,
  "message": "Booking created. Complete KHQR payment before hold expires.",
  "data": {
    "booking_code": "CF-20261212-8F4K2A",
    "status": "PENDING",
    "pricing": {
      "subtotal_usd": "16.00",
      "discount_usd": "1.60",
      "total_usd": "14.40",
      "currency": "KHR",
      "exchange_rate": "4100.00",
      "payable_amount": "59000"
    },
    "payment": {
      "payment_uuid": "7b1f3c22-89ab-4def-9012-abcdef123456",
      "provider": "BAKONG_KHQR",
      "status": "PENDING",
      "khqr_payload": "00020101021229...",
      "khqr_md5": "e4d909c290d0fb1ca068ffaddf22cbd0",
      "expires_at": "2026-12-12T10:35:00Z"
    }
  }
}
```

### 2.9 Payment API (Order 9)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/payments/{paymentUuid}/status` | `customer` (owner) | Queries backend + provider verification; returns `PAID`/`PENDING`/`EXPIRED` |
| `POST` | `/api/v1/payments/{paymentUuid}/sandbox-simulate` | Auth (`sandbox` env only) | Simulates `PAID`, `FAILED`, or `EXPIRED` provider callback in Sandbox mode |
| `POST` | `/api/v1/webhooks/payments/{provider}` | Signed Webhook | Idempotent signed provider webhook handler |
| `GET` | `/api/v1/admin/payments` | `cashier` / `cinema_admin` / `super_admin` | List branch/global payment records |
| `POST` | `/api/v1/admin/payments/{paymentUuid}/reconcile` | `cashier` / `cinema_admin` / `super_admin` | Trigger provider re-verification or authorized reconciliation with audit log |
| `POST` | `/api/v1/admin/payments/{paymentUuid}/refund` | `cashier` / `cinema_admin` / `super_admin` | Refund `PAID` booking (`reason` required) + void ticket + release future seats |

### 2.10 Ticket API (Order 10)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/tickets` | `customer` | List customer's E-Tickets (upcoming & past) |
| `GET` | `/api/v1/tickets/{ticketCode}` | `customer` (owner) | Retrieve full E-Ticket details & QR payload (`CF1:<code >:<token>`) |

### 2.11 Staff API (Order 11)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/staff/tickets/validate` | `ticket_staff` / `cinema_admin` / `super_admin` | Atomic QR validation (`ACTIVE -> USED`) |
| `GET` | `/api/v1/staff/tickets/scans` | `ticket_staff` / `cinema_admin` / `super_admin` | Recent scan audit feed for assigned branch |

#### Sample: `POST /api/v1/staff/tickets/validate`
Request:
```json
{
  "qr_payload": "CF1:TKT-9F4K2M:4d8e2c...",
  "device_info": "Gate-2-Scanner"
}
```
Response (`200 OK`):
```json
{
  "success": true,
  "message": "Ticket valid. Entry approved.",
  "data": {
    "ticket_code": "TKT-9F4K2M",
    "status": "USED",
    "checked_in_at": "2026-12-12T12:15:04Z",
    "movie_title": "Avatar: Fire and Ash",
    "theater_name": "Hall 1 (IMAX)",
    "seats": "D5, D6",
    "customer_name": "Sokha Chan"
  }
}
```

### 2.12 Admin & Reporting API (Order 12)
| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/dashboard` | Admin roles | Branch/global KPI summary |
| `GET` | `/api/v1/admin/bookings` | `booking_manager` / `cinema_admin` / `super_admin` | Search & filter bookings |
| `POST` | `/api/v1/admin/bookings/{code}/release-hold` | `booking_manager` / `cinema_admin` / `super_admin` | Release stuck unpaid booking/hold + audit log |
| `GET` / `POST` / `PATCH` | `/api/v1/admin/promotions` | `cinema_admin` / `super_admin` | Manage discount campaigns |
| `GET` / `POST` / `PATCH` | `/api/v1/admin/staff` | `cinema_admin` (branch) / `super_admin` | Manage staff & role assignments |
| `GET` | `/api/v1/admin/reports/sales` | `cashier` / `cinema_admin` / `super_admin` | Daily/monthly revenue (`USD` & `KHR`) |
| `GET` | `/api/v1/admin/reports/occupancy` | `cinema_admin` / `super_admin` | Seat occupancy rate by movie/theater/showtime |
| `GET` | `/api/v1/admin/audit-logs` | `cinema_admin` (scoped) / `super_admin` | Inspect immutable audit trail |
| `GET` / `PATCH` | `/api/v1/admin/settings` | `super_admin` | Read/update operational parameters (`seat_hold_ttl_seconds`, `usd_to_khr_rate`) |

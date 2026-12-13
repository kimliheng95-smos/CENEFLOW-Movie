# CINEFLOW — Security Requirements

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Scope:** Laravel API, MySQL Database, Flutter Customer App, Angular Admin & Staff Dashboard, Infrastructure

---

## 1. Authentication & Token Security
1. **Password Hashing:** All user passwords hashed using `Bcrypt` (cost >= 12) or `Argon2id`. Plaintext passwords are never logged or returned.
2. **Sanctum Token Management:**
   - API tokens stored hashed (`SHA-256`) in `personal_access_tokens`.
   - Separate expiration / revocation rules for customer mobile sessions vs. elevated admin/staff tokens (recommended admin/staff token TTL: `12 hours`; customer token TTL: `30 days` with device logout revocation).
3. **Mobile Token Storage:** Flutter MUST store bearer tokens exclusively in `flutter_secure_storage` (iOS Keychain / Android EncryptedSharedPreferences / Keystore), never in plain `SharedPreferences`.
4. **Brute-Force Protection:** Rate-limit `/auth/login` (e.g., `5 attempts / minute` per IP + email) and log failed login attempts for security monitoring.

---

## 2. Authorization, RBAC & Branch Isolation
1. **Deny by Default:** Every protected endpoint requires explicit middleware checks (`auth:sanctum` + `permission:<slug>`).
2. **Strict Branch Isolation (`BranchScopeMiddleware` + Policies):**
   - `cinema_admin`, `ticket_staff`, and branch-assigned `cashier` / `booking_manager` carry a non-null `users.cinema_branch_id`.
   - Every query and route-model binding for theaters, showtimes, bookings, payments, tickets, staff, and reports MUST enforce `resource.cinema_branch_id === user.cinema_branch_id` unless the actor holds `super_admin` (or global `movie_manager` for movie catalog only).
   - Cross-branch modification attempts return `403 Forbidden` and emit a security warning log.
3. **Privilege Escalation Prevention:** `cinema_admin` can create/manage branch staff (`ticket_staff`, `cashier`, `booking_manager`) ONLY within their own `cinema_branch_id` and CANNOT assign `super_admin` or `cinema_admin` roles.

---

## 3. Booking & Financial Integrity Controls
1. **Zero Client Trust:** Client requests never dictate seat prices, promo discount amounts, exchange rates, hold TTLs, or payment confirmation status.
2. **Payment Verification & Webhook Security:**
   - Webhook endpoint `/api/v1/webhooks/payments/{provider}` MUST verify cryptographic signature (`HMAC-SHA256` or provider public key) and reject requests with invalid signatures (`401`/`403`) while recording the raw attempt in `payment_webhooks`.
   - Reject stale webhook timestamps beyond replay tolerance (e.g., `5 minutes`) when provider includes timestamp headers.
   - Sandbox simulator routes (`/sandbox-simulate`) MUST NOT be registered or reachable when `APP_ENV=production` or `PAYMENT_MODE=bakong`.
3. **Idempotency:** `POST /api/v1/bookings` requires `Idempotency-Key` so network retries during flaky mobile connectivity do not create duplicate charges or bookings.
4. **Immutable Confirmed Payments:** Confirmed `PAID` rows cannot be edited to alter amount, currency, or provider reference. Refunds require `payments.refund` permission, a non-empty `reason`, and an atomic `audit_logs` entry.

---

## 4. E-Ticket QR Token Security
1. **High Entropy Opaque Tokens:** Each ticket secret is generated using `bin2hex(random_bytes(32))` (256 bits of entropy), preventing sequential/predictable ticket enumeration (`TKT-0001`, `TKT-0002`).
2. **Hash-at-Rest:** Only `SHA-256(raw_token)` is stored in `tickets.token_hash`. Even if database backups leak, attackers cannot forge QR check-in payloads.
3. **Atomic Single-Use Check-In:** Validation and `ACTIVE -> USED` transition run inside a single `SELECT ... FOR UPDATE` transaction; every scan attempt (valid or invalid) is persisted to `ticket_scans`.

---

## 5. Input Validation, Transport & AppSec
| Threat Vector | Mitigation Standard |
| :--- | :--- |
| **HTTPS / MITM** | TLS 1.2/1.3 enforced in Staging & Production via Nginx; HSTS enabled; no plaintext HTTP in production mobile builds |
| **SQL Injection** | 100% parameterized queries via Eloquent / Query Builder; raw SQL prohibited unless bound parameters are explicitly verified |
| **XSS & CSRF** | Strict JSON API responses (`Content-Type: application/json`), Angular built-in DOM sanitization + strict Content-Security-Policy (CSP), CORS restricted to approved admin/mobile origins |
| **Mass Assignment** | Explicit `$fillable` / validated `FormRequest::validated()` DTOs on every Laravel model/controller |
| **File Uploads** | Movie posters/avatars validated by strict MIME magic bytes (`jpeg`, `png`, `webp`), max file size (`<= 5MB`), randomized UUID filenames, stored outside executable web roots |
| **Rate Limiting** | Tiered limits: Auth (`5/min`), Seat Hold (`15/min`), Checkout (`10/min`), Staff QR Scan (`60/min`), General Read (`120/min`) |
| **Secret Management** | `.env` excluded via `.gitignore`; separate credentials per environment (`local`, `development`, `staging`, `production`); periodic key rotation |

---

## 6. Immutable Audit Trail (`audit_logs`)
Mandatory audit logging for:
- Confirmed payment reconciliation or manual status sync
- Payment refunds (`old_values`, `new_values`, `reason`)
- Seat blocking / unblocking on showtimes
- Manual booking cancellations or hold releases by staff/admin
- Staff creation, suspension, role changes, and branch reassignments
- System settings modifications (`usd_to_khr_rate`, `seat_hold_ttl_seconds`)

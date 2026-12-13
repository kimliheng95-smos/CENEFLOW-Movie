# CINEFLOW — Release Checklist (Version 1.0)

Tracks all **27 Release Requirements** from Phase 14 across Stage 1 through Stage 8.

- **Progress:** `25 / 27` completed in repository & local verification (`2` live cloud server operations — VPS production deploy & live backup restore drill — have templates ready in `deploy/` for go-live execution)

---

## 1. Planning & Design (Stage 1)
- [x] **SRS drafted** — [SRS.md](SRS.md)
- [x] **System Architecture documented** — [ARCHITECTURE.md](ARCHITECTURE.md)
- [x] **Database ERD & DDL completed** — [DATABASE_ERD.md](DATABASE_ERD.md) & [schema.sql](../database/schema.sql)
- [x] **UI/UX all screens & states specified** — [UI_UX_DESIGN.md](UI_UX_DESIGN.md)
  - Supporting specs: [BUSINESS_RULES.md](BUSINESS_RULES.md), [API_DOCUMENTATION.md](API_DOCUMENTATION.md), [SECURITY.md](SECURITY.md), [TEST_PLAN.md](TEST_PLAN.md)

## 2. Backend (Stage 2)
- [x] Authentication & RBAC (Sanctum + 7 Roles + Branch Isolation)
- [x] All REST APIs implemented (`/api/v1` Modules 1–12, 68 registered routes)
- [x] Database migrations & constraints matching `schema.sql` (verified on SQLite & MariaDB `10.4.32`)
- [x] Validation & standardized error handling (`ApiResponse` + `DomainException` + `bootstrap/app.php`)
- [x] API tests passing per module (`15 passed, 135 assertions`)

## 3. Booking & Payment (Stage 3)
- [x] Seat locking & expiration (`ORDER BY id ASC FOR UPDATE` + 5-min TTL + `ReleaseExpiredSeatHoldsJob`)
- [x] Double booking prevention (`showtime_seats` + `booking_seats.active_lock` + 10-user MariaDB concurrency probe passed)
- [x] Payment verification (Bakong KHQR TLV + Sandbox Gateway, `USD` & `KHR`, amount/currency checks)
- [x] Duplicate callback protection (`payment_webhooks` deduplication + `Idempotency-Key` + HMAC verification)
- [x] QR ticket validation (`SHA-256` token hash + atomic `ACTIVE -> USED` + 5-device scan probe passed)

## 4. Frontend (Stages 4–6)
- [x] Flutter customer app (`mobile/`: GetX + Dio + Repository pattern + KHQR + offline QR ticket cache)
- [x] Angular admin dashboard (`admin-web/`: Overview KPIs, Branches, Theater Seat Builder, Movies, Showtimes, Bookings, Payments/Refunds, Promotions, Staff RBAC, Reports, Audit Logs & Settings)
- [x] Staff ticket scanning (`staff-checkin` view + live scan audit feed)
- [x] Loading / Error / Empty / Offline / No Internet / Seat Conflict / Payment Failed / Expired / Session Expired states implemented
- [x] Responsive UI across mobile (`mobile/`) and web console (`admin-web/`)

## 5. Quality & Production (Stages 7–8)
- [x] Unit & integration tests passing (Laravel `15 passed`, Flutter `4 passed`, Angular `2 passed`)
- [x] E2E critical workflows passing (Backend hold -> checkout -> KHQR -> webhook -> QR ticket -> check-in + refund)
- [x] Security review completed ([SECURITY.md](SECURITY.md) controls implemented)
- [x] Load & recovery tests verified (10-user & 5-scanner MariaDB concurrency probe + hold expiration job)
- [x] CI/CD pipeline configured ([ci-cd.yml](../.github/workflows/ci-cd.yml))
- [ ] Production deployment *(Nginx TLS/Reverb & Supervisor configs ready in `deploy/`; pending live VPS/domain)*
- [ ] Backup & restore verified *(Encrypted backup script ready in `deploy/backup-and-restore.sh`; pending live server restore drill)*
- [x] Monitoring & portfolio documentation finalized ([DEPLOYMENT.md](DEPLOYMENT.md), [USER_GUIDE.md](USER_GUIDE.md), [README.md](../README.md))

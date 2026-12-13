# CINEFLOW — Cinema Ticket Booking & Operations Ecosystem

**CINEFLOW** is a full-stack cinema ticketing, KHQR payment verification, QR e-ticketing, and branch operations platform built with a **Laravel 12 Modular Monolith REST API**, a **Flutter Customer Mobile App (Android & iOS)**, and an **Angular Admin & Staff Dashboard**.

---

## System Architecture

```mermaid
flowchart LR
    Flutter["Flutter Customer App (GetX + Dio + Offline QR)"] --> Nginx["Nginx + HTTPS"]
    Angular["Angular Admin & Staff Dashboard"] --> Nginx
    Nginx --> Laravel["Laravel 12 Modular Monolith (/api/v1 + Sanctum)"]
    Laravel --> MySQL["MySQL / MariaDB (InnoDB FOR UPDATE + Unique Guards)"]
    Laravel --> Queue["Local: DB Queue/Cache | Prod: Redis + Laravel Reverb"]
    Laravel --> Bakong["Payment Adapter (Bakong KHQR + Sandbox)"]
    Laravel --> FCM["Firebase Cloud Messaging (FCM)"]
```

---

## Key Engineering Highlights (Challenges & Solutions)

1. **Zero Double Booking Under Concurrency (`SELECT ... FOR UPDATE` + InnoDB Deadlock Prevention):**
   - Seat holds lock `showtime_seats` in deterministic primary-key order (`ORDER BY id ASC FOR UPDATE`) and enforce a storage-engine `active_lock` virtual unique index on `booking_seats`.
   - Verified with a **10-process parallel MariaDB concurrency probe** (`1` hold win, `9` `409 SEAT_ALREADY_RESERVED`, `0` deadlocks).
2. **Idempotent KHQR Payment & Signed Webhook Verification (`USD` & `KHR`):**
   - Built an EMVCo KHQR TLV + CRC-16 payload builder (`PaymentGatewayInterface` with `BakongKhqrGateway` and `SandboxPaymentGateway`).
   - Webhooks validate HMAC signatures, guard against unverified `event_id` poisoning, and deduplicate replays safely.
3. **Single-Use Cryptographic QR Tickets & Offline Customer Access:**
   - Generates 256-bit random tokens stored as `SHA-256` hashes (`qr_hash`); staff check-in runs atomically inside `FOR UPDATE` transactions (`5-device` parallel probe: `1` check-in win, `4` `409 TICKET_ALREADY_USED`).
   - Flutter caches confirmed E-Tickets locally for offline cinema lobby entry.
4. **Role-Based Access Control & Strict Branch Isolation:**
   - 7 roles (`customer`, `super_admin`, `cinema_admin`, `movie_manager`, `booking_manager`, `cashier`, `ticket_staff`) enforced via middleware & service policies with immutable `audit_logs`.

---

## Repository Structure

```text
CINEFLOW/
├── backend/                 # Laravel 12 Modular Monolith API (/api/v1, 68 routes)
├── mobile/                  # Flutter Customer App (GetX, Dio, Offline QR, 9 UI States)
├── admin-web/               # Angular 22 Admin & Staff Dashboard + QR Gate Check-In
├── database/
│   └── schema.sql           # Complete MySQL 8+/MariaDB DDL & RBAC/Settings Seeds
├── deploy/                  # Nginx TLS/Reverb config, Supervisor workers, Encrypted Backup script
├── documentation/           # SRS, Architecture, ERD, API Docs, Security, UI/UX, Test Plan, User Guide
├── screenshots/             # Portfolio visual captures
└── .github/workflows/       # Automated CI/CD (Pint, PHPUnit, Flutter, Angular, Staging/Prod)
```

---

## Quick Start & Documentation

- **Setup & Demo Credentials:** [User & Operations Guide](documentation/USER_GUIDE.md)
- **Production Deployment & DR:** [Deployment Guide](documentation/DEPLOYMENT.md)
- **Full Technical Specs:**
  - [SRS](documentation/SRS.md) · [Architecture](documentation/ARCHITECTURE.md) · [Database ERD](documentation/DATABASE_ERD.md)
  - [API Documentation](documentation/API_DOCUMENTATION.md) · [Business Rules](documentation/BUSINESS_RULES.md)
  - [UI/UX Design](documentation/UI_UX_DESIGN.md) · [Security](documentation/SECURITY.md) · [Test Plan](documentation/TEST_PLAN.md)
  - [Release Checklist](documentation/RELEASE_CHECKLIST.md)

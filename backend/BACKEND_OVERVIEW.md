# CINEFLOW Backend (Laravel Modular Monolith REST API)

> **Status:** Scheduled for **Stage 2 — Backend First** & **Stage 3 — Booking Engine** (after Stage 1 documentation approval).

## Planned Module Layout

```text
app/
├── Modules/
│   ├── Authentication/
│   ├── Users/
│   ├── Cinemas/
│   ├── Movies/
│   ├── Theaters/
│   ├── Seats/
│   ├── Showtimes/
│   ├── Bookings/
│   ├── Payments/
│   ├── Tickets/
│   ├── Promotions/
│   └── Reports/
├── Http/
├── Models/
├── Services/
├── Jobs/
├── Events/
└── Notifications/
```

See [documentation/ARCHITECTURE.md](../documentation/ARCHITECTURE.md) and [documentation/API_DOCUMENTATION.md](../documentation/API_DOCUMENTATION.md) for the exact specification.

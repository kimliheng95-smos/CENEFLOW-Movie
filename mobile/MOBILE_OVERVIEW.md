# CINEFLOW Mobile (Flutter Customer App — Android & iOS)

> **Status:** Scheduled for **Stage 4 — Flutter** (after Stage 2 & Stage 3 APIs are tested and passing).

## Planned Tech Stack & Structure

- **Architecture:** Flutter + GetX + Dio + Repository Pattern + Secure Storage + QR Generator/Viewer + Firebase FCM
- **Directory Layout:**

```text
lib/
├── core/
│   ├── config/
│   ├── constants/
│   ├── network/
│   ├── middleware/
│   ├── storage/
│   ├── theme/
│   └── utils/
├── data/
│   ├── models/
│   ├── providers/
│   └── repositories/
├── modules/
│   ├── auth/
│   ├── home/
│   ├── movies/
│   ├── cinemas/
│   ├── showtimes/
│   ├── seats/
│   ├── bookings/
│   ├── checkout/
│   ├── tickets/
│   ├── profile/
│   └── notifications/
├── routes/
├── shared/
└── main.dart
```

See [documentation/UI_UX_DESIGN.md](../documentation/UI_UX_DESIGN.md) for screens, user journey, and all required UI states.

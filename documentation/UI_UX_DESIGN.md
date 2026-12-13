# CINEFLOW — UI/UX Design & State Specification

- **Document Version:** `1.0.0`
- **Stage:** `Stage 1 — Foundation`
- **Clients Covered:** Flutter Customer App (`Android` / `iOS`) & Angular Admin/Staff Dashboard

---

## 1. Visual Design Language & Tokens

### 1.1 Cinema Dark Theme Palette
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `bg-primary` | `#0B0D14` | App canvas & main scaffold background |
| `bg-surface` | `#141824` | Cards, bottom sheets, movie tiles, admin panels |
| `bg-elevated` | `#1D2335` | Dialogs, sticky checkout bar, active tabs |
| `accent-crimson` | `#E50914` | Primary CTA buttons (Book Now, Pay with KHQR) |
| `accent-gold` | `#F59E0B` | VIP badges, star ratings, countdown warning highlight |
| `text-primary` | `#F8FAFC` | Primary headings & active labels |
| `text-secondary` | `#94A3B8` | Metadata, runtime, branch address, secondary text |
| `state-success` | `#10B981` | Confirmed booking, Paid KHQR, Valid QR Check-In |
| `state-danger` | `#EF4444` | Errors, Expired hold, Duplicate/Invalid QR scan |

### 1.2 Seat Map Visual Legend (`STANDARD`, `VIP`, `COUPLE`)
| Seat State / Tier | Visual Treatment | Interactive? |
| :--- | :--- | :---: |
| `AVAILABLE (STANDARD)` | Outlined rounded square (`#334155` fill, `#64748B` border) | Yes |
| `AVAILABLE (VIP)` | Gold-accented wider seat (`#1E1B12` fill, `#F59E0B` border) | Yes |
| `AVAILABLE (COUPLE)` | Double-width sofa icon (`#2A1628` fill, `#EC4899` border) | Yes |
| `SELECTED (Local)` | Solid Crimson (`#E50914`) with crisp white check/label | Yes |
| `HELD (Other User)` | Amber-dimmed lock badge (`#78350F` fill, lock icon) | No |
| `BOOKED` | Muted dark slate with subtle cross/fill (`#1E293B`) | No |
| `BLOCKED (Admin)` | Dashed grey / maintenance slash icon (`#0F172A`) | No |

### 1.3 Typography & Localization
- **Fonts:** `Plus Jakarta Sans` / `Inter` (Latin & numerals) paired with `Noto Sans Khmer` / `Battambang` for crisp Khmer script legibility.
- **Time & Currency Display:** Always display showtimes in **`Asia/Phnom_Penh` (`UTC+7`)** and show both `USD` (`$8.00`) and `KHR` (`32,800 ៛`) cleanly at checkout.

---

## 2. Customer End-to-End Journey (Flutter Mobile)

```mermaid
flowchart LR
    Splash["1. Splash & Onboarding"] --> Auth["2. Sign In / Sign Up"]
    Auth --> Home["3. Home & Movie Discovery"]
    Home --> Details["4. Movie Details"]
    Details --> Branch["5. Select Cinema Branch"]
    Branch --> Showtime["6. Select Showtime (Date & Screen)"]
    Showtime --> Seats["7. Interactive Seat Map"]
    Seats --> Summary["8. Booking Summary + 5:00 Timer"]
    Summary --> KHQR["9. Checkout & Dynamic KHQR"]
    KHQR --> Verify["10. Payment Verification"]
    Verify --> ETicket["11. E-Ticket (Offline QR Code)"]
    ETicket --> CheckIn["12. Cinema Gate Check-in"]
```

### Flutter Screen Inventory (Phase 8 Alignment)
1. **Splash & Onboarding:** Checks stored token via `flutter_secure_storage`, validates `/auth/me`, caches offline E-Tickets, routes to Home or Sign In.
2. **Sign In / Sign Up:** Email/phone login, validation feedback, password visibility toggle, guest browsing option up to seat selection (prompts auth before holding seats).
3. **Home & Movie Discovery:** Featured carousel (`NOW_SHOWING`), genre filter chips, `COMING_SOON` tab, live search, notification bell badge.
4. **Movie Details:** Backdrop banner, trailer link, synopsis, duration, age rating, genres, primary **Select Branch & Showtime** CTA.
5. **Cinema Branch Selection:** Branch cards with distance/city, theater formats (`2D`, `3D`, `IMAX`), address.
6. **Showtime Selection:** Horizontal 7-day calendar strip (Phnom Penh local dates), grouped by theater format (`IMAX`, `2D`), showing base price and live seat availability badge.
7. **Interactive Seat Map:** Zoomable/pannable grid (`InteractiveViewer`), curved screen header, tier legend (`STANDARD`, `VIP`, `COUPLE`), bottom bar showing selected seat codes & live subtotal (`$ + ៛`).
8. **Booking Summary:** Selected movie, branch, hall, showtime, seats, promo code input (`Validate` button), currency toggle (`USD` / `KHR`), visible **5:00 countdown timer**.
9. **Checkout & Dynamic KHQR:** Renders official KHQR card (`qr_flutter`) with amount in selected currency, expiry countdown, "Download / Save QR", and **Sandbox Simulator controls** (visible only in non-production builds).
10. **Booking Confirmation:** Celebratory confirmation state transitioning directly to E-Ticket view.
11. **My Tickets & QR Code:** Upcoming vs. Past tabs; **confirmed tickets cached locally** so QR opens instantly even with zero internet at underground cinema lobbies.
12. **Profile & Booking History:** User profile, Khmer/English toggle, payment/booking history with status chips, logout.

---

## 3. Mandatory UI State Matrix (Phase 2 Requirement)

Every customer screen MUST implement all applicable states below — never leaving raw exceptions or frozen spinners:

| State | Trigger Condition | UI Representation | User Action / Recovery |
| :--- | :--- | :--- | :--- |
| **1. Loading State** | Initial API fetch or transaction in flight | Shimmer skeleton cards matching final layout (movie grid, seat matrix skeleton, button inline spinner) | Prevent duplicate taps (`isSubmitting` lock) |
| **2. Empty State** | No movies match search, no showtimes on chosen date, no tickets/notifications | Custom cinema illustration + clear explanation ("No showtimes available for this date") | "Clear Filters" or "Pick Another Date / Branch" button |
| **3. Error State** | `500` server error, `422` validation failure, unexpected response | Inline field errors for `422`; clean error card with request ID for `5xx` | "Try Again" button calling repository reload |
| **4. Offline State** | Device enters offline mode while browsing cached content | Persistent top amber banner ("Offline mode — viewing saved data"); booking/payment CTAs disabled | Allow opening saved **My Tickets** QR offline; block new holds cleanly |
| **5. No Internet** | Socket timeout / DNS failure when submitting action | Non-blocking snackbar or dedicated connection lost view ("No internet connection detected") | "Retry Connection" button; safe idempotent retry on checkout |
| **6. Seat Already Reserved** | `409 SEAT_ALREADY_RESERVED` when holding seats | Highlight conflicting seat IDs in red/amber shake animation + clear alert ("Seat D5 was just reserved by another guest") | Auto-refresh seat map immediately; user picks adjacent seats |
| **7. Payment Failed** | `FAILED` status from KHQR provider or sandbox failure | Red status card explaining failure without losing hold (if timer > 0) | "Retry KHQR Payment" (if hold still active) or "Back to Showtimes" |
| **8. Booking Expired** | Hold countdown reaches `00:00` or API returns `410 BOOKING_EXPIRED` | Modal/sheet locking checkout ("Your 5-minute reservation expired and seats were released") | Single primary CTA: "Select Seats Again" returning to refreshed Seat Map |
| **9. Session Expired** | `401 UNAUTHENTICATED` / `SESSION_EXPIRED` | Clear session timeout prompt clearing invalid token securely | "Sign In Again" preserving target movie/showtime route |

---

## 4. Angular Admin & Staff Dashboard Architecture (Phase 9)

- **Role-Aware Sidebar Navigation:** Dynamically renders menu modules based on authenticated user's RBAC permissions (`super_admin`, `cinema_admin`, `movie_manager`, `booking_manager`, `cashier`, `ticket_staff`).
- **Branch Context Pill:** Displays active `cinema_branch` lock for branch-scoped staff, or branch switcher dropdown for `super_admin`.
- **Key Modules:**
  1. **Overview Dashboard:** Today's ticket count, revenue (`USD` & `KHR`), active holds count, top movies, occupancy chart.
  2. **Branches & Theaters:** Interactive grid editor (`rows x cols`) allowing drag/click assignment of `STANDARD`, `VIP`, `COUPLE`, or aisle gaps.
  3. **Movies & Showtimes:** Visual timeline preventing theater overlaps; one-click showtime seat provisioning & seat blocking modal.
  4. **Bookings & Payments:** Filterable tables, hold countdown inspection, cashier reconciliation modal, mandatory reason modal for refunds (writes `audit_logs`).
  5. **Staff QR Check-In View:** Full-screen camera/USB scanner input with instant green (**APPROVED** + seat numbers) / red (**ALREADY USED / WRONG BRANCH / INVALID**) audio & visual feedback + recent scan log.
  6. **Reports, Audit Logs & Settings:** Exportable CSV revenue/occupancy reports, before/after JSON diff viewer for `audit_logs`, runtime settings editor.

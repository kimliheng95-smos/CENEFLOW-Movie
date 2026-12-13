# CINEFLOW — User & Operations Guide

## 1. Local Demo Credentials (Seeded via `DemoUsersSeeder`)
> Available only in `local`, `development`, and `testing` environments (`Password`: `Cineflow@2026!`).

| Role | Email | Branch Scope |
| :--- | :--- | :--- |
| **Super Admin** | `superadmin@cineflow.local` | Global (All Branches) |
| **Cinema Admin (AEON)** | `admin.aeon@cineflow.local` | `CF-PP-AEON1` |
| **Cinema Admin (TK)** | `admin.tk@cineflow.local` | `CF-PP-TK` |
| **Movie Manager** | `movies@cineflow.local` | Global Movie Catalog |
| **Cashier (AEON)** | `cashier.aeon@cineflow.local` | `CF-PP-AEON1` |
| **Ticket Staff (AEON)** | `staff.aeon@cineflow.local` | `CF-PP-AEON1` |
| **Customer** | `customer@cineflow.local` | Customer App |

---

## 2. Running Locally

### Backend (Laravel API)
```bash
cd backend
php artisan migrate:fresh --seed
php artisan serve
# In a second terminal for scheduled hold cleanup & async notifications:
php artisan queue:work
php artisan schedule:work
```

### Flutter Customer Mobile App
```bash
cd mobile
flutter pub get

# 1. Run on Android Emulator (recommended — already configured for http://10.0.2.2:8000/api/v1):
flutter run -d emulator-5554

# 2. Or run in Chrome Web Browser (uses http://127.0.0.1:8000/api/v1):
flutter run -d chrome
```
> **Note:** On Windows, always pass `-d emulator-5554` or `-d chrome`. Running `-d windows` requires Visual Studio "Desktop development with C++" workload (`MSVC` + `CMake` + `Windows 10 SDK`).
> *(Also note: `backend/php artisan serve --host=0.0.0.0 --port=8000` or `php artisan serve` on `127.0.0.1:8000` must be running so Android Emulator `10.0.2.2:8000` can reach the API.)*

### Angular Admin & Staff Dashboard
```bash
cd admin-web
npm install
npm start
# Opens http://localhost:4200
```

---

## 3. Core Workflows

### Customer Booking Journey
1. Sign in or register in the Flutter app.
2. Browse **Now Showing**, open a movie, select branch & showtime.
3. Select seats (`STANDARD`, `VIP`, `COUPLE`) and tap **Hold Seats (5 Min)**.
4. Optionally apply promo code `OPENING10`, choose **`KHR`** or **`USD`**, and tap **Proceed to KHQR Payment**.
5. Scan KHQR (or use **Simulate PAID** in sandbox mode) → E-Ticket QR is immediately generated and cached offline under **My Tickets**.

### Staff Gate Check-In
1. Ticket Staff logs into Angular Admin (`staff.aeon@cineflow.local`).
2. Opens **QR Ticket Check-In**, scans/pastes `CF1:TKT-...` payload.
3. First valid scan marks ticket `USED` and grants entry; any duplicate scan or wrong-branch ticket is blocked and logged to `ticket_scans`.

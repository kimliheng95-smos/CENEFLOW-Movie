import { Component, inject } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { AuthService } from '../core/services/auth.service';

interface NavItem {
  label: string;
  route: string;
  permission?: string;
}

@Component({
  selector: 'app-admin-shell',
  standalone: true,
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  template: `
    <div class="shell">
      <aside class="sidebar">
        <div class="logo">
          <span class="logo-mark">CF</span>
          <div>
            <strong>CINEFLOW</strong>
            <small>Operations Console</small>
          </div>
        </div>

        <nav class="nav">
          @for (item of visibleNavItems(); track item.route) {
            <a [routerLink]="item.route" routerLinkActive="active" class="nav-link">
              {{ item.label }}
            </a>
          }
        </nav>

        <div class="user-card">
          <div class="user-name">{{ auth.user()?.full_name }}</div>
          <div class="user-meta">
            {{ auth.user()?.roles?.join(', ') }}
          </div>
          <div class="branch-pill">
            {{ auth.user()?.branch?.name ?? 'Global Scope (All Branches)' }}
          </div>
          <button class="btn btn-secondary logout-btn" (click)="auth.logout()">Sign Out</button>
        </div>
      </aside>

      <main class="main-content">
        <router-outlet />
      </main>
    </div>
  `,
  styles: [`
    .shell { display: grid; grid-template-columns: 250px 1fr; min-height: 100vh; }
    .sidebar {
      position: sticky;
      top: 0;
      height: 100vh;
      align-self: start;
      overflow-y: auto;
      background: var(--bg-surface);
      border-right: 1px solid var(--border-subtle);
      padding: 1.25rem;
      display: flex;
      flex-direction: column;
      gap: 1.25rem;
    }
    .logo { display: flex; align-items: center; gap: 0.75rem; }
    .logo-mark {
      width: 36px; height: 36px; border-radius: 10px;
      background: var(--accent-crimson); color: #fff;
      display: grid; place-items: center; font-weight: 900;
    }
    .logo small { display: block; color: var(--text-secondary); font-size: 0.72rem; }
    .nav { display: flex; flex-direction: column; gap: 0.3rem; flex: 1; }
    .nav-link {
      color: var(--text-secondary);
      text-decoration: none;
      padding: 0.6rem 0.8rem;
      border-radius: 10px;
      font-size: 0.88rem;
      font-weight: 500;
    }
    .nav-link:hover { background: var(--bg-elevated); color: var(--text-primary); }
    .nav-link.active { background: var(--accent-crimson); color: #fff; font-weight: 700; }
    .user-card {
      border-top: 1px solid var(--border-subtle);
      padding-top: 1rem;
      display: flex;
      flex-direction: column;
      gap: 0.35rem;
    }
    .user-name { font-weight: 700; font-size: 0.9rem; }
    .user-meta { color: var(--accent-gold); font-size: 0.75rem; text-transform: uppercase; }
    .branch-pill {
      font-size: 0.74rem;
      color: var(--text-secondary);
      background: var(--bg-primary);
      padding: 0.35rem 0.55rem;
      border-radius: 8px;
      margin-bottom: 0.4rem;
    }
    .logout-btn { width: 100%; }
    .main-content { padding: 1.75rem; overflow-x: auto; }
    @media (max-width: 900px) {
      .shell { grid-template-columns: 1fr; }
      .sidebar {
        position: static;
        height: auto;
        border-right: none;
        border-bottom: 1px solid var(--border-subtle);
      }
    }
  `],
})
export class AdminShellComponent {
  readonly auth = inject(AuthService);

  private readonly navItems: NavItem[] = [
    { label: 'Overview & Reports', route: '/dashboard', permission: 'reports.view' },
    { label: 'QR Ticket Check-In', route: '/staff-checkin', permission: 'tickets.validate' },
    { label: 'Cinema Branches', route: '/branches', permission: 'branches.view' },
    { label: 'Theaters & Seat Map', route: '/theaters', permission: 'theaters.manage' },
    { label: 'Movies & Genres', route: '/movies', permission: 'movies.view' },
    { label: 'Showtimes & Seats', route: '/showtimes', permission: 'showtimes.view' },
    { label: 'Bookings & Holds', route: '/bookings', permission: 'bookings.manage' },
    { label: 'Payments & Refunds', route: '/payments', permission: 'payments.view' },
    { label: 'Promotions', route: '/promotions', permission: 'promotions.manage' },
    { label: 'Staff & RBAC', route: '/staff', permission: 'staff.manage' },
    { label: 'Audit Logs & Settings', route: '/audit-settings', permission: 'audit_logs.view' },
  ];

  visibleNavItems(): NavItem[] {
    return this.navItems.filter((item) => !item.permission || this.auth.hasPermission(item.permission));
  }
}

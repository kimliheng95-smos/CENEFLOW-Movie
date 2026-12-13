import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService } from '../../core/services/auth.service';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="login-wrapper">
      <div class="spotlight spotlight-crimson"></div>
      <div class="spotlight spotlight-gold"></div>

      <div class="login-card">
        <div class="logo-stage">
          <div class="crest-ring">
            <div class="crest-core">
              <svg viewBox="0 0 24 24" fill="none" aria-hidden="true">
                <rect x="3" y="4" width="18" height="16" rx="3" stroke="currentColor" stroke-width="1.8" />
                <path d="M7 4v16M17 4v16M3 9h4M3 15h4M17 9h4M17 15h4" stroke="currentColor" stroke-width="1.6" />
                <path d="M10.5 9.5l4 2.5-4 2.5v-5z" fill="currentColor" />
              </svg>
            </div>
          </div>
          <div class="brand-lockup">
            <h1>CINEFLOW</h1>
            <div class="cinema-tag">
              <span></span>
              <small>OPERATIONS &bull; ADMIN PORTAL</small>
              <span></span>
            </div>
          </div>
        </div>

        <p class="subtitle">Ticketing, Branch Controls, Cashier Reconciliation &amp; QR Check-In</p>

        <form (ngSubmit)="submit()">
          <label for="login-email">Email Address</label>
          <div class="field-wrap">
            <svg class="field-icon" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <rect x="3" y="5" width="18" height="14" rx="2.5" stroke="currentColor" stroke-width="1.7" />
              <path d="M4 7l8 6 8-6" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" />
            </svg>
            <input
              id="login-email"
              class="input with-icon"
              type="email"
              name="email"
              autocomplete="username"
              [(ngModel)]="email"
              required
              placeholder="superadmin@cineflow.local"
            />
          </div>

          <label for="login-password">Password</label>
          <div class="field-wrap">
            <svg class="field-icon" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <rect x="5" y="11" width="14" height="9" rx="2" stroke="currentColor" stroke-width="1.7" />
              <path d="M8 11V8a4 4 0 118 0v3" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" />
            </svg>
            <input
              id="login-password"
              class="input with-icon with-toggle"
              [type]="showPassword() ? 'text' : 'password'"
              name="password"
              autocomplete="current-password"
              [(ngModel)]="password"
              required
              placeholder="••••••••••••"
            />
            <button
              type="button"
              class="eye-btn"
              (click)="showPassword.set(!showPassword())"
              [attr.aria-label]="showPassword() ? 'Hide password' : 'Show password'"
            >
              {{ showPassword() ? 'Hide' : 'Show' }}
            </button>
          </div>

          @if (error()) {
            <div class="error-box">{{ error() }}</div>
          }

          <button class="btn btn-primary full submit-cta" type="submit" [disabled]="loading()">
            @if (loading()) {
              <span class="spinner"></span>
              <span>Signing in...</span>
            } @else {
              <span>Sign In to Dashboard</span>
            }
          </button>
        </form>

        <div class="quick-roles">
          <span class="quick-label">Quick Demo Access:</span>
          <div class="role-pills">
            <button type="button" class="role-pill" (click)="fillDemo('superadmin@cineflow.local')">Super Admin</button>
            <button type="button" class="role-pill" (click)="fillDemo('admin.aeon@cineflow.local')">AEON Admin</button>
            <button type="button" class="role-pill" (click)="fillDemo('cashier.aeon@cineflow.local')">Cashier</button>
            <button type="button" class="role-pill" (click)="fillDemo('staff.aeon@cineflow.local')">QR Staff</button>
          </div>
        </div>
      </div>
    </div>
  `,
  styles: [`
    .login-wrapper { position: relative; overflow: hidden; min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 1.5rem; background: radial-gradient(circle at top, #280a17 0%, #0d1019 48%, #07080d 100%); }
    .spotlight { position: absolute; border-radius: 50%; filter: blur(80px); pointer-events: none; }
    .spotlight-crimson { width: 420px; height: 420px; top: -140px; left: 50%; transform: translateX(-50%); background: rgba(229, 9, 20, 0.24); }
    .spotlight-gold { width: 260px; height: 260px; bottom: -90px; right: 18%; background: rgba(245, 158, 11, 0.12); }
    .login-card { position: relative; z-index: 1; width: 100%; max-width: 440px; padding: 2.1rem 2rem 1.8rem; border-radius: 22px; background: rgba(20, 24, 36, 0.88); border: 1px solid rgba(255, 255, 255, 0.08); box-shadow: 0 28px 65px rgba(0, 0, 0, 0.65); backdrop-filter: blur(18px); animation: fadeUp 0.55s ease-out both; }
    .logo-stage { display: flex; flex-direction: column; align-items: center; text-align: center; margin-bottom: 0.7rem; }
    .crest-ring { position: relative; width: 68px; height: 68px; border-radius: 50%; display: grid; place-items: center; background: linear-gradient(135deg, #e50914, #991b1b); border: 1.5px solid rgba(245, 158, 11, 0.6); animation: logoPop 0.7s cubic-bezier(0.34, 1.56, 0.64, 1) both, haloBeat 2.6s ease-in-out 0.7s infinite alternate; }
    .crest-ring::before { content: ''; position: absolute; inset: -6px; border-radius: 50%; border: 1px dashed rgba(245, 158, 11, 0.45); animation: spin 16s linear infinite; }
    .crest-core { width: 32px; height: 32px; color: #fff; display: grid; place-items: center; }
    .brand-lockup { margin-top: 0.85rem; animation: fadeUp 0.5s ease-out 0.12s both; }
    h1 { margin: 0; font-size: 1.6rem; font-weight: 900; letter-spacing: 0.18em; }
    .cinema-tag { display: inline-flex; align-items: center; gap: 0.45rem; margin-top: 0.25rem; }
    .cinema-tag span { width: 18px; height: 1.5px; background: var(--accent-crimson); }
    .cinema-tag small { color: var(--accent-gold); font-size: 0.68rem; font-weight: 800; letter-spacing: 0.16em; }
    .subtitle { text-align: center; color: var(--text-secondary); font-size: 0.82rem; line-height: 1.45; margin: 0.35rem 0 1.35rem; }
    label { display: block; font-size: 0.78rem; font-weight: 600; color: var(--text-secondary); margin: 0.85rem 0 0.38rem; }
    .field-wrap { position: relative; display: flex; align-items: center; }
    .field-icon { position: absolute; left: 0.85rem; width: 17px; height: 17px; color: var(--text-secondary); pointer-events: none; }
    .input.with-icon { padding-left: 2.55rem; background: rgba(9, 11, 18, 0.85); border-color: rgba(255, 255, 255, 0.1); }
    .input.with-icon:focus { border-color: var(--accent-crimson); box-shadow: 0 0 0 3px rgba(229, 9, 20, 0.18); }
    .input.with-toggle { padding-right: 3.5rem; }
    .eye-btn { position: absolute; right: 0.55rem; background: transparent; border: none; color: var(--text-secondary); font-size: 0.75rem; font-weight: 700; cursor: pointer; padding: 0.35rem 0.5rem; }
    .submit-cta { width: 100%; margin-top: 1.25rem; padding: 0.8rem 1rem; border-radius: 999px; font-size: 0.94rem; background: linear-gradient(135deg, #e50914, #b91c1c); box-shadow: 0 10px 24px rgba(229, 9, 20, 0.34); }
    .spinner { width: 16px; height: 16px; border: 2px solid rgba(255, 255, 255, 0.35); border-top-color: #fff; border-radius: 50%; animation: spin 0.75s linear infinite; }
    .error-box { margin-top: 1rem; padding: 0.75rem; border-radius: 10px; background: rgba(239, 68, 68, 0.14); color: #fca5a5; font-size: 0.84rem; }
    .quick-roles { margin-top: 1.3rem; padding-top: 1rem; border-top: 1px solid rgba(255, 255, 255, 0.08); text-align: center; }
    .quick-label { display: block; font-size: 0.73rem; color: var(--text-secondary); margin-bottom: 0.5rem; }
    .role-pills { display: flex; flex-wrap: wrap; justify-content: center; gap: 0.4rem; }
    .role-pill { background: rgba(255, 255, 255, 0.05); border: 1px solid rgba(255, 255, 255, 0.12); color: var(--text-secondary); border-radius: 999px; padding: 0.28rem 0.68rem; font-size: 0.74rem; font-weight: 600; cursor: pointer; }
    .role-pill:hover { border-color: var(--accent-gold); color: var(--accent-gold); }
    @keyframes logoPop { from { opacity: 0; transform: scale(0.65); } to { opacity: 1; transform: scale(1); } }
    @keyframes fadeUp { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: translateY(0); } }
    @keyframes haloBeat { from { box-shadow: 0 0 18px rgba(229, 9, 20, 0.35); } to { box-shadow: 0 0 36px rgba(229, 9, 20, 0.65); } }
    @keyframes spin { to { transform: rotate(360deg); } }
  `],
})
export class LoginComponent {
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);

  email = '';
  password = '';
  loading = signal(false);
  showPassword = signal(false);
  error = signal<string | null>(null);

  fillDemo(demoEmail: string): void {
    this.email = demoEmail;
    this.password = 'Cineflow@2026!';
    this.error.set(null);
  }

  async submit(): Promise<void> {
    this.loading.set(true);
    this.error.set(null);
    try {
      const user = await this.auth.login(this.email.trim(), this.password);
      if (user.roles.length === 1 && user.roles[0] === 'customer') {
        this.auth.clearSession();
        this.error.set('Customer accounts cannot access the Admin/Staff dashboard.');
        return;
      }
      if (this.auth.hasPermission('tickets.validate') && !this.auth.hasPermission('reports.view')) {
        await this.router.navigateByUrl('/staff-checkin');
      } else {
        await this.router.navigateByUrl('/dashboard');
      }
    } catch (err: any) {
      this.error.set(err?.error?.message ?? 'Invalid credentials or server unreachable.');
    } finally {
      this.loading.set(false);
    }
  }
}

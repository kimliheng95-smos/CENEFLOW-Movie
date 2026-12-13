import { Injectable, computed, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Router } from '@angular/router';
import { firstValueFrom } from 'rxjs';
import { environment } from '../../../environments/environment';
import { ApiResponseEnvelope, AuthUser } from '../models/api.models';

const TOKEN_KEY = 'cineflow_admin_token';
const USER_KEY = 'cineflow_admin_user';

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly router = inject(Router);

  readonly token = signal<string | null>(this.loadStoredToken());
  readonly user = signal<AuthUser | null>(this.loadStoredUser());
  readonly isAuthenticated = computed(() => !!this.token() && !!this.user());

  getToken(): string | null {
    return this.token();
  }

  hasPermission(permission: string): boolean {
    const u = this.user();
    if (!u) return false;
    if (u.roles.includes('super_admin')) return true;
    return u.permissions.includes(permission);
  }

  hasAnyPermission(permissions: string[]): boolean {
    return permissions.some((p) => this.hasPermission(p));
  }

  async login(email: string, password: string): Promise<AuthUser> {
    const res = await firstValueFrom(
      this.http.post<ApiResponseEnvelope<{ user: AuthUser; token: string }>>(
        `${environment.apiBaseUrl}/auth/login`,
        { email, password, device_name: 'angular-admin-web' }
      )
    );
    localStorage.setItem(TOKEN_KEY, res.data.token);
    localStorage.setItem(USER_KEY, JSON.stringify(res.data.user));
    this.token.set(res.data.token);
    this.user.set(res.data.user);
    return res.data.user;
  }

  async refreshMe(): Promise<AuthUser | null> {
    if (!this.getToken()) return null;
    try {
      const res = await firstValueFrom(
        this.http.get<ApiResponseEnvelope<AuthUser>>(`${environment.apiBaseUrl}/auth/me`)
      );
      localStorage.setItem(USER_KEY, JSON.stringify(res.data));
      this.user.set(res.data);
      return res.data;
    } catch {
      this.clearSession();
      return null;
    }
  }

  async logout(): Promise<void> {
    try {
      await firstValueFrom(this.http.post(`${environment.apiBaseUrl}/auth/logout`, {}));
    } catch {
      // Ignore network error on logout
    } finally {
      this.clearSession();
      void this.router.navigateByUrl('/login');
    }
  }

  clearSession(): void {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
    this.token.set(null);
    this.user.set(null);
  }

  private loadStoredToken(): string | null {
    try {
      return localStorage.getItem(TOKEN_KEY);
    } catch {
      return null;
    }
  }

  private loadStoredUser(): AuthUser | null {
    try {
      const raw = localStorage.getItem(USER_KEY);
      return raw ? (JSON.parse(raw) as AuthUser) : null;
    } catch {
      return null;
    }
  }
}

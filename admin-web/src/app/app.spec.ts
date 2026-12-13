import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideRouter } from '@angular/router';
import { App } from './app';
import { AuthService } from './core/services/auth.service';

describe('CINEFLOW Admin Web', () => {
  beforeEach(async () => {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [provideRouter([]), provideHttpClient()],
    }).compileComponents();
  });

  it('creates root application component', () => {
    const fixture = TestBed.createComponent(App);
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('evaluates RBAC permissions and super_admin wildcard accurately', () => {
    const auth = TestBed.inject(AuthService);
    expect(auth.isAuthenticated()).toBe(false);

    auth.user.set({
      id: 2,
      uuid: 'u-2',
      full_name: 'Gate Staff',
      email: 'staff@cineflow.local',
      cinema_branch_id: 1,
      roles: ['ticket_staff'],
      permissions: ['tickets.validate', 'movies.view'],
    });

    expect(auth.hasPermission('tickets.validate')).toBe(true);
    expect(auth.hasPermission('settings.manage')).toBe(false);

    auth.user.set({
      id: 1,
      uuid: 'u-1',
      full_name: 'Super Admin',
      email: 'super@cineflow.local',
      cinema_branch_id: null,
      roles: ['super_admin'],
      permissions: [],
    });

    expect(auth.hasPermission('settings.manage')).toBe(true);
  });

  it('reactively updates isAuthenticated when token and user signals change', () => {
    const auth = TestBed.inject(AuthService);
    expect(auth.isAuthenticated()).toBe(false);

    auth.token.set('test-token-123');
    auth.user.set({
      id: 1,
      uuid: 'u-1',
      full_name: 'Super Admin',
      email: 'super@cineflow.local',
      cinema_branch_id: null,
      roles: ['super_admin'],
      permissions: [],
    });

    expect(auth.isAuthenticated()).toBe(true);

    auth.clearSession();
    expect(auth.isAuthenticated()).toBe(false);
  });
});

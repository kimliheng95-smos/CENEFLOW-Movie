import { Routes } from '@angular/router';
import { authGuard, permissionGuard } from './core/guards/auth.guard';
import { AdminShellComponent } from './layout/admin-shell.component';
import { LoginComponent } from './features/auth/login.component';
import { DashboardComponent } from './features/dashboard/dashboard.component';
import { StaffCheckinComponent } from './features/staff-checkin/staff-checkin.component';
import { BranchesComponent } from './features/branches/branches.component';
import { TheatersComponent } from './features/theaters/theaters.component';
import { MoviesComponent } from './features/movies/movies.component';
import { ShowtimesComponent } from './features/showtimes/showtimes.component';
import { BookingsComponent } from './features/bookings/bookings.component';
import { PaymentsComponent } from './features/payments/payments.component';
import { PromotionsComponent } from './features/promotions/promotions.component';
import { StaffComponent } from './features/staff/staff.component';
import { AuditSettingsComponent } from './features/audit-settings/audit-settings.component';

export const routes: Routes = [
  { path: 'login', component: LoginComponent },
  {
    path: '',
    component: AdminShellComponent,
    canActivate: [authGuard],
    children: [
      { path: '', redirectTo: 'dashboard', pathMatch: 'full' },
      {
        path: 'dashboard',
        component: DashboardComponent,
        canActivate: [permissionGuard(['reports.view'])],
      },
      {
        path: 'staff-checkin',
        component: StaffCheckinComponent,
        canActivate: [permissionGuard(['tickets.validate'])],
      },
      {
        path: 'branches',
        component: BranchesComponent,
        canActivate: [permissionGuard(['branches.view'])],
      },
      {
        path: 'theaters',
        component: TheatersComponent,
        canActivate: [permissionGuard(['theaters.manage'])],
      },
      {
        path: 'movies',
        component: MoviesComponent,
        canActivate: [permissionGuard(['movies.view'])],
      },
      {
        path: 'showtimes',
        component: ShowtimesComponent,
        canActivate: [permissionGuard(['showtimes.view'])],
      },
      {
        path: 'bookings',
        component: BookingsComponent,
        canActivate: [permissionGuard(['bookings.manage'])],
      },
      {
        path: 'payments',
        component: PaymentsComponent,
        canActivate: [permissionGuard(['payments.view'])],
      },
      {
        path: 'promotions',
        component: PromotionsComponent,
        canActivate: [permissionGuard(['promotions.manage'])],
      },
      {
        path: 'staff',
        component: StaffComponent,
        canActivate: [permissionGuard(['staff.manage'])],
      },
      {
        path: 'audit-settings',
        component: AuditSettingsComponent,
        canActivate: [permissionGuard(['audit_logs.view'])],
      },
    ],
  },
  { path: '**', redirectTo: '' },
];

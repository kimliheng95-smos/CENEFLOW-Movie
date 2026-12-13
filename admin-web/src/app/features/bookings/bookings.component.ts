import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-bookings',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="header-row">
      <div>
        <h2>Booking Management ({{ bookings().length }})</h2>
        <p class="sub">Customer reservations, seat assignments &amp; live 5-min hold tracking</p>
      </div>
      <div class="filters">
        <select [(ngModel)]="statusFilter" (ngModelChange)="load()">
          <option value="">All Statuses</option>
          <option value="CONFIRMED">CONFIRMED</option>
          <option value="PENDING">PENDING</option>
          <option value="EXPIRED">EXPIRED</option>
          <option value="CANCELLED">CANCELLED</option>
        </select>
        <input
          class="input search-box"
          [(ngModel)]="search"
          placeholder="Booking code, customer name or email..."
          (keyup.enter)="load()"
        />
        <button class="btn btn-secondary" (click)="load()">Search</button>
      </div>
    </div>

    <div class="card">
      <table>
        <thead>
          <tr>
            <th>Booking / Ticket</th>
            <th>Customer</th>
            <th>Movie &amp; Showtime</th>
            <th>Seats</th>
            <th>Total</th>
            <th>Status</th>
            <th>Action</th>
          </tr>
        </thead>
        <tbody>
          @for (b of bookings(); track b.booking_code) {
            <tr>
              <td>
                <strong>{{ b.booking_code }}</strong>
                @if (b.ticket_code) {
                  <br><small style="color:var(--accent-gold)">QR: {{ b.ticket_code }}</small>
                }
              </td>
              <td>
                <strong>{{ b.customer?.full_name ?? 'Guest / Unknown' }}</strong>
                @if (b.customer?.email) {
                  <br><small style="color:var(--text-secondary)">{{ b.customer.email }}</small>
                }
                @if (b.customer?.phone) {
                  <br><small style="color:var(--text-secondary)">{{ b.customer.phone }}</small>
                }
              </td>
              <td>
                <strong>{{ b.showtime?.movie_title }}</strong>
                <br><small style="color:var(--text-secondary)">{{ b.showtime?.branch_name }} &middot; {{ b.showtime?.theater_name }}</small>
                @if (b.showtime?.starts_at_local) {
                  <br><small style="color:var(--text-secondary)">{{ formatLocal(b.showtime.starts_at_local) }}</small>
                }
              </td>
              <td>{{ seatLabels(b) }}</td>
              <td>
                <strong>\${{ b.pricing?.total_usd }}</strong>
                @if (b.pricing?.total_khr_estimate) {
                  <br><small style="color:var(--text-secondary)">{{ b.pricing.total_khr_estimate }} ៛</small>
                }
              </td>
              <td>
                <span
                  class="badge"
                  [class.badge-success]="b.status === 'CONFIRMED'"
                  [class.badge-warning]="b.status === 'PENDING'"
                  [class.badge-danger]="b.status === 'CANCELLED' || b.status === 'EXPIRED'"
                >
                  {{ b.status }}
                </span>
              </td>
              <td>
                @if (b.status === 'PENDING') {
                  <button class="btn btn-danger" (click)="releaseHold(b.booking_code)">Release Hold</button>
                }
              </td>
            </tr>
          } @empty {
            <tr>
              <td colspan="7" style="text-align:center;color:var(--text-secondary);padding:1.5rem">
                No bookings found yet.
              </td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  `,
  styles: [`
    .header-row { display: flex; justify-content: space-between; align-items: center; margin-bottom: 1.25rem; gap: 1rem; flex-wrap: wrap; }
    h2 { margin: 0; }
    .sub { color: var(--text-secondary); margin: 0.25rem 0 0; font-size: 0.85rem; }
    .filters { display: flex; gap: 0.5rem; flex-wrap: wrap; align-items: center; }
    .filters select { width: auto; min-width: 150px; }
    .search-box { min-width: 240px; width: auto; }
  `],
})
export class BookingsComponent implements OnInit {
  private readonly api = inject(CineflowApiService);

  bookings = signal<any[]>([]);
  search = '';
  statusFilter = '';

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/admin/bookings', {
      search: this.search,
      status: this.statusFilter || undefined,
    });
    this.bookings.set(res.data);
  }

  seatLabels(b: any): string {
    return (b.seats ?? []).map((s: any) => s.seat_code).join(', ');
  }

  formatLocal(iso: string): string {
    return iso.replace('T', ' ').slice(0, 16);
  }

  async releaseHold(code: string): Promise<void> {
    await this.api.post(`/admin/bookings/${code}/release-hold`, { reason: 'Admin manual hold release' });
    await this.load();
  }
}

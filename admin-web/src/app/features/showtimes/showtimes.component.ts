import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-showtimes',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Showtimes & Seat Availability Control</h2>
    @if (auth.hasPermission('showtimes.manage')) {
      <div class="card form-card">
        <h3>Schedule Showtime (Overlap Checked)</h3>
        <form class="form-grid" (ngSubmit)="create()">
          <select name="movie_id" [(ngModel)]="form.movie_id" required>
            @for (m of movies(); track m.id) { <option [value]="m.id">{{ m.title }}</option> }
          </select>
          <select name="theater_id" [(ngModel)]="form.theater_id" required>
            @for (t of theaters(); track t.id) { <option [value]="t.id">{{ t.name }} ({{ t.screen_type }})</option> }
          </select>
          <input class="input" type="datetime-local" name="starts_at" [(ngModel)]="form.starts_at" required />
          <input class="input" type="number" step="0.5" name="base_price" [(ngModel)]="form.base_price_usd" placeholder="Base USD" required />
          <button class="btn btn-primary" type="submit">Schedule</button>
        </form>
        @if (msg()) { <p class="feedback">{{ msg() }}</p> }
      </div>
    }

    <div class="card">
      <table>
        <thead><tr><th>Movie</th><th>Branch / Theater</th><th>Starts (Local)</th><th>Base Price</th><th>Free Seats</th><th>Seat Control</th></tr></thead>
        <tbody>
          @for (s of showtimes(); track s.id) {
            <tr>
              <td><strong>{{ s.movie?.title }}</strong></td>
              <td>{{ s.branch?.name }} · {{ s.theater?.name }}</td>
              <td>{{ s.starts_at_local }}</td>
              <td>\${{ s.base_price_usd }}</td>
              <td>{{ s.available_seats_count }}</td>
              <td><button class="btn btn-secondary" (click)="inspectSeats(s.id)">Block / Unblock</button></td>
            </tr>
          }
        </tbody>
      </table>
    </div>

    @if (seatMap(); as map) {
      <div class="card" style="margin-top:1rem">
        <h3>Live Seats for Showtime #{{ map.showtime.id }} ({{ map.showtime.movie_title }})</h3>
        <div class="seat-chips">
          @for (seat of map.seats; track seat.seat_id) {
            <button
              class="seat-chip"
              [class.blocked]="seat.status === 'BLOCKED'"
              [class.booked]="seat.status === 'BOOKED'"
              (click)="toggleBlock(map.showtime.id, seat)"
              [disabled]="seat.status === 'BOOKED' || seat.status === 'HELD'">
              {{ seat.seat_code }} ({{ seat.status }})
            </button>
          }
        </div>
      </div>
    }
  `,
  styles: [`
    h2 { margin-top: 0; }
    .form-card { margin-bottom: 1.25rem; }
    .form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 0.7rem; }
    .feedback { color: var(--accent-gold); margin: 0.7rem 0 0; font-size: 0.85rem; }
    .seat-chips { display: flex; flex-wrap: wrap; gap: 0.45rem; }
    .seat-chip {
      padding: 0.45rem 0.65rem; border-radius: 8px; border: 1px solid var(--border-subtle);
      background: var(--bg-elevated); color: var(--text-primary); font-size: 0.76rem; cursor: pointer;
    }
    .seat-chip.blocked { background: rgba(239, 68, 68, 0.25); border-color: var(--state-danger); }
    .seat-chip.booked { opacity: 0.5; cursor: not-allowed; }
  `],
})
export class ShowtimesComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  movies = signal<any[]>([]);
  theaters = signal<any[]>([]);
  showtimes = signal<any[]>([]);
  seatMap = signal<any>(null);
  msg = signal<string | null>(null);

  form = { movie_id: 1, theater_id: 1, starts_at: '', base_price_usd: 8.0 };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const [mRes, stRes] = await Promise.all([
      this.api.get<any[]>('/movies'),
      this.api.get<any[]>('/showtimes'),
    ]);
    this.movies.set(mRes.data);
    this.showtimes.set(stRes.data);
    if (this.auth.hasPermission('theaters.manage')) {
      const thRes = await this.api.get<any[]>('/admin/theaters');
      this.theaters.set(thRes.data);
    }
  }

  async create(): Promise<void> {
    this.msg.set(null);
    try {
      await this.api.post('/admin/showtimes', this.form);
      this.msg.set('Showtime scheduled and seats provisioned.');
      await this.load();
    } catch (err: any) {
      this.msg.set(err?.error?.message ?? 'Failed to schedule showtime.');
    }
  }

  async inspectSeats(showtimeId: number): Promise<void> {
    const res = await this.api.get<any>(`/showtimes/${showtimeId}/seats`);
    this.seatMap.set(res.data);
  }

  async toggleBlock(showtimeId: number, seat: any): Promise<void> {
    if (seat.status === 'BLOCKED') {
      await this.api.post(`/admin/showtimes/${showtimeId}/seats/unblock`, { seat_ids: [seat.seat_id] });
    } else if (seat.status === 'AVAILABLE') {
      await this.api.post(`/admin/showtimes/${showtimeId}/seats/block`, {
        seat_ids: [seat.seat_id],
        reason: 'Admin UI Block',
      });
    }
    await this.inspectSeats(showtimeId);
  }
}

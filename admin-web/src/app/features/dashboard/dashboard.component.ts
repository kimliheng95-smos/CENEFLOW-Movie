import { Component, OnInit, inject, signal } from '@angular/core';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  template: `
    <div class="header-row">
      <div>
        <h2>Executive Overview & Sales Reports</h2>
        <p class="sub">Real-time branch KPIs, dual-currency sales & seat occupancy (UTC → Asia/Phnom_Penh)</p>
      </div>
      <div class="actions">
        <button class="btn btn-secondary" (click)="loadAll()">Refresh</button>
        <button class="btn btn-primary" (click)="exportOccupancyCsv()">Export Occupancy CSV</button>
      </div>
    </div>

    @if (loading()) {
      <div class="card">Loading KPI metrics...</div>
    } @else if (error()) {
      <div class="card error">{{ error() }}</div>
    } @else {
      <div class="kpi-grid">
        <div class="card kpi">
          <span class="label">Gross Revenue (USD)</span>
          <strong class="value gold">\${{ kpi()?.gross_revenue_usd ?? '0.00' }}</strong>
          <small>{{ kpi()?.gross_revenue_khr_estimate ?? 0 }} ៛</small>
        </div>
        <div class="card kpi">
          <span class="label">Confirmed Bookings</span>
          <strong class="value">{{ kpi()?.confirmed_bookings_count ?? 0 }}</strong>
          <small>{{ kpi()?.tickets_sold ?? 0 }} seats sold</small>
        </div>
        <div class="card kpi">
          <span class="label">Checked-In Tickets</span>
          <strong class="value green">{{ kpi()?.tickets_checked_in ?? 0 }}</strong>
          <small>Validated at gates</small>
        </div>
        <div class="card kpi">
          <span class="label">Active Seat Holds</span>
          <strong class="value">{{ kpi()?.active_seat_holds ?? 0 }}</strong>
          <small>5-min live locks</small>
        </div>
      </div>

      <div class="two-col">
        <div class="card">
          <h3>Sales Breakdown by Currency</h3>
          <table>
            <thead>
              <tr><th>Currency</th><th>Transactions</th><th>Total Amount</th><th>USD Equiv.</th></tr>
            </thead>
            <tbody>
              @for (row of sales()?.breakdown_by_currency ?? []; track row.currency) {
                <tr>
                  <td><span class="badge badge-muted">{{ row.currency }}</span></td>
                  <td>{{ row.tx_count }}</td>
                  <td>{{ row.total_amount }}</td>
                  <td>\${{ row.total_usd }}</td>
                </tr>
              } @empty {
                <tr><td colspan="4" class="empty">No settled payments recorded yet.</td></tr>
              }
            </tbody>
          </table>
        </div>

        <div class="card">
          <h3>Showtime Occupancy</h3>
          <table>
            <thead>
              <tr><th>Movie</th><th>Theater</th><th>Booked / Total</th><th>Occupancy</th></tr>
            </thead>
            <tbody>
              @for (occ of occupancy(); track occ.showtime_id) {
                <tr>
                  <td>{{ occ.movie_title }}</td>
                  <td>{{ occ.theater_name }}</td>
                  <td>{{ occ.booked_seats }} / {{ occ.total_seats }}</td>
                  <td><span class="badge badge-warning">{{ occ.occupancy_percent }}%</span></td>
                </tr>
              } @empty {
                <tr><td colspan="4" class="empty">No scheduled showtimes found.</td></tr>
              }
            </tbody>
          </table>
        </div>
      </div>
    }
  `,
  styles: [`
    .header-row { display: flex; justify-content: space-between; align-items: center; gap: 1rem; margin-bottom: 1.5rem; flex-wrap: wrap; }
    h2 { margin: 0; }
    .sub { color: var(--text-secondary); margin: 0.25rem 0 0; font-size: 0.85rem; }
    .actions { display: flex; gap: 0.6rem; }
    .kpi-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 1rem; margin-bottom: 1.5rem; }
    .kpi { display: flex; flex-direction: column; gap: 0.35rem; }
    .label { color: var(--text-secondary); font-size: 0.78rem; text-transform: uppercase; }
    .value { font-size: 1.75rem; font-weight: 800; }
    .gold { color: var(--accent-gold); }
    .green { color: var(--state-success); }
    .two-col { display: grid; grid-template-columns: repeat(auto-fit, minmax(360px, 1fr)); gap: 1rem; }
    .empty { color: var(--text-secondary); text-align: center; padding: 1.5rem; }
    .error { color: var(--state-danger); }
  `],
})
export class DashboardComponent implements OnInit {
  private readonly api = inject(CineflowApiService);

  loading = signal(true);
  error = signal<string | null>(null);
  kpi = signal<any>(null);
  sales = signal<any>(null);
  occupancy = signal<any[]>([]);

  async ngOnInit(): Promise<void> {
    await this.loadAll();
  }

  async loadAll(): Promise<void> {
    this.loading.set(true);
    this.error.set(null);
    try {
      const [dashRes, salesRes, occRes] = await Promise.all([
        this.api.get<any>('/admin/dashboard'),
        this.api.get<any>('/admin/reports/sales'),
        this.api.get<any[]>('/admin/reports/occupancy'),
      ]);
      this.kpi.set(dashRes.data);
      this.sales.set(salesRes.data);
      this.occupancy.set(occRes.data);
    } catch (err: any) {
      this.error.set(err?.error?.message ?? 'Failed to load dashboard data.');
    } finally {
      this.loading.set(false);
    }
  }

  exportOccupancyCsv(): void {
    const rows = this.occupancy();
    const header = 'showtime_id,movie_title,branch_name,theater_name,starts_at_utc,booked_seats,total_seats,occupancy_percent';
    const lines = rows.map((r) =>
      [r.showtime_id, `"${r.movie_title}"`, `"${r.branch_name}"`, `"${r.theater_name}"`, r.starts_at_utc, r.booked_seats, r.total_seats, r.occupancy_percent].join(',')
    );
    const blob = new Blob([[header, ...lines].join('\n')], { type: 'text/csv;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'cineflow-occupancy-report.csv';
    a.click();
    URL.revokeObjectURL(url);
  }
}

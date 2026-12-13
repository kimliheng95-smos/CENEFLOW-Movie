import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-staff-checkin',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="header-row">
      <div>
        <h2>Staff QR Ticket Check-In</h2>
        <p class="sub">Atomic single-use ticket validation (SELECT ... FOR UPDATE) · Branch-Isolated</p>
      </div>
      <button class="btn btn-secondary" (click)="loadScans()">Refresh Scan Feed</button>
    </div>

    <div class="grid">
      <div class="card">
        <h3>Scan / Paste QR Payload</h3>
        <form (ngSubmit)="validateQr()">
          <label>QR Payload (from Barcode Scanner or Camera)</label>
          <input
            class="input"
            name="qrPayload"
            [(ngModel)]="qrPayload"
            placeholder="CF1:TKT-XXXXXXXX:..."
            required
          />
          <label>Gate / Device Label</label>
          <input class="input" name="deviceInfo" [(ngModel)]="deviceInfo" placeholder="Gate-1-Scanner" />

          <button class="btn btn-primary full" type="submit" [disabled]="submitting()">
            {{ submitting() ? 'Validating...' : 'Validate & Check-In Ticket' }}
          </button>
        </form>

        @if (result(); as res) {
          <div class="result-box" [class.ok]="res.ok" [class.fail]="!res.ok">
            <strong>{{ res.ok ? 'ENTRY APPROVED' : res.errorCode }}</strong>
            <p>{{ res.message }}</p>
            @if (res.data) {
              <div class="details">
                <div>Movie: {{ res.data.movie_title }}</div>
                <div>Theater: {{ res.data.theater_name }}</div>
                <div>Seats: <strong>{{ res.data.seats }}</strong></div>
                <div>Guest: {{ res.data.customer_name }}</div>
              </div>
            }
          </div>
        }
      </div>

      <div class="card">
        <h3>Recent Gate Scan Audit Log</h3>
        <table>
          <thead>
            <tr><th>Ticket</th><th>Result</th><th>Device</th><th>Time (UTC)</th></tr>
          </thead>
          <tbody>
            @for (s of scans(); track s.id) {
              <tr>
                <td>{{ s.ticket?.ticket_code ?? 'Unknown' }}</td>
                <td>
                  <span class="badge" [class.badge-success]="s.scan_result === 'SUCCESS'" [class.badge-danger]="s.scan_result !== 'SUCCESS'">
                    {{ s.scan_result }}
                  </span>
                </td>
                <td>{{ s.device_info ?? '-' }}</td>
                <td>{{ s.scanned_at }}</td>
              </tr>
            } @empty {
              <tr><td colspan="4" class="empty">No QR scans logged yet.</td></tr>
            }
          </tbody>
        </table>
      </div>
    </div>
  `,
  styles: [`
    .header-row { display: flex; justify-content: space-between; align-items: center; margin-bottom: 1.25rem; }
    h2 { margin: 0; }
    .sub { color: var(--text-secondary); margin: 0.25rem 0 0; font-size: 0.85rem; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(360px, 1fr)); gap: 1rem; }
    label { display: block; font-size: 0.8rem; color: var(--text-secondary); margin: 0.75rem 0 0.35rem; }
    .full { width: 100%; margin-top: 1rem; padding: 0.75rem; }
    .result-box { margin-top: 1.25rem; padding: 1rem; border-radius: 10px; }
    .result-box.ok { background: rgba(16, 185, 129, 0.14); border: 1px solid var(--state-success); }
    .result-box.fail { background: rgba(239, 68, 68, 0.14); border: 1px solid var(--state-danger); }
    .details { margin-top: 0.6rem; font-size: 0.88rem; display: grid; gap: 0.25rem; }
    .empty { color: var(--text-secondary); text-align: center; padding: 1.5rem; }
  `],
})
export class StaffCheckinComponent implements OnInit {
  private readonly api = inject(CineflowApiService);

  qrPayload = '';
  deviceInfo = 'Gate-1-Web';
  submitting = signal(false);
  result = signal<{ ok: boolean; message: string; errorCode?: string; data?: any } | null>(null);
  scans = signal<any[]>([]);

  async ngOnInit(): Promise<void> {
    await this.loadScans();
  }

  async loadScans(): Promise<void> {
    try {
      const res = await this.api.get<any[]>('/staff/tickets/scans');
      this.scans.set(res.data);
    } catch {
      // Ignore on init
    }
  }

  async validateQr(): Promise<void> {
    if (!this.qrPayload.trim()) return;
    this.submitting.set(true);
    try {
      const res = await this.api.post<any>('/staff/tickets/validate', {
        qr_payload: this.qrPayload.trim(),
        device_info: this.deviceInfo.trim() || 'Gate-Web',
      });
      this.result.set({ ok: true, message: res.message, data: res.data });
      this.qrPayload = '';
    } catch (err: any) {
      this.result.set({
        ok: false,
        errorCode: err?.error?.error_code ?? 'INVALID_QR',
        message: err?.error?.message ?? 'Validation failed.',
      });
    } finally {
      this.submitting.set(false);
      await this.loadScans();
    }
  }
}

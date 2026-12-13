import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-payments',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Payments &amp; Cashier Reconciliation ({{ payments().length }})</h2>
    @if (msg()) { <div class="card notice">{{ msg() }}</div> }

    <div class="card">
      <table>
        <thead>
          <tr>
            <th>Booking</th>
            <th>Customer</th>
            <th>Provider</th>
            <th>Amount</th>
            <th>Status</th>
            <th>Paid At</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          @for (p of payments(); track p.payment_uuid) {
            <tr>
              <td>
                <strong>{{ p.booking_code }}</strong>
                <br><small style="color:var(--text-secondary)">{{ p.provider_reference }}</small>
              </td>
              <td>
                <strong>{{ p.customer?.full_name ?? '-' }}</strong>
                @if (p.customer?.email) {
                  <br><small style="color:var(--text-secondary)">{{ p.customer.email }}</small>
                }
              </td>
              <td>{{ p.provider }}</td>
              <td>{{ p.currency === 'KHR' ? p.amount + ' ៛' : '$' + p.amount }}</td>
              <td>
                <span
                  class="badge"
                  [class.badge-success]="p.status === 'PAID'"
                  [class.badge-warning]="p.status === 'PENDING'"
                  [class.badge-danger]="p.status === 'FAILED' || p.status === 'REFUNDED'"
                >
                  {{ p.status }}
                </span>
              </td>
              <td>{{ p.paid_at ?? '-' }}</td>
              <td class="acts">
                @if (p.status === 'PENDING' && auth.hasPermission('payments.reconcile')) {
                  <button class="btn btn-secondary" (click)="reconcile(p.payment_uuid)">Reconcile</button>
                }
                @if (p.status === 'PAID' && auth.hasPermission('payments.refund')) {
                  <button class="btn btn-danger" (click)="openRefund(p.payment_uuid)">Refund</button>
                }
              </td>
            </tr>
          } @empty {
            <tr>
              <td colspan="7" style="text-align:center;color:var(--text-secondary);padding:1.5rem">
                No payment transactions found.
              </td>
            </tr>
          }
        </tbody>
      </table>
    </div>

    @if (refundTarget()) {
      <div class="card refund-box">
        <h3>Mandatory Refund Audit Reason</h3>
        <input class="input" [(ngModel)]="refundReason" placeholder="Explain reason for refund..." />
        <div class="acts" style="margin-top:0.75rem">
          <button class="btn btn-danger" (click)="confirmRefund()">Confirm Refund &amp; Void Ticket</button>
          <button class="btn btn-secondary" (click)="refundTarget.set(null)">Cancel</button>
        </div>
      </div>
    }
  `,
  styles: [`
    h2 { margin-top: 0; }
    .notice { margin-bottom: 1rem; color: var(--accent-gold); }
    .acts { display: flex; gap: 0.45rem; }
    .refund-box { margin-top: 1rem; border-color: var(--state-danger); }
  `],
})
export class PaymentsComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  payments = signal<any[]>([]);
  msg = signal<string | null>(null);
  refundTarget = signal<string | null>(null);
  refundReason = '';

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/admin/payments');
    this.payments.set(res.data);
  }

  async reconcile(uuid: string): Promise<void> {
    await this.api.post(`/admin/payments/${uuid}/reconcile`, { note: 'Cashier web reconciliation' });
    this.msg.set('Payment reconciled with provider and logged to Audit Trail.');
    await this.load();
  }

  openRefund(uuid: string): void {
    this.refundReason = '';
    this.refundTarget.set(uuid);
  }

  async confirmRefund(): Promise<void> {
    const uuid = this.refundTarget();
    if (!uuid || !this.refundReason.trim()) return;
    await this.api.post(`/admin/payments/${uuid}/refund`, { reason: this.refundReason.trim() });
    this.refundTarget.set(null);
    this.msg.set('Payment refunded, E-Ticket voided, and audit log recorded.');
    await this.load();
  }
}

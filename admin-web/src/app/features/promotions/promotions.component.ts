import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-promotions',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Promotion Campaigns</h2>
    <div class="card form-card">
      <h3>Create Promotion Code</h3>
      <form class="form-grid" (ngSubmit)="create()">
        <input class="input" name="code" [(ngModel)]="form.code" placeholder="PROMO20" required />
        <input class="input" name="name" [(ngModel)]="form.name" placeholder="Campaign Name" required />
        <select name="discount_type" [(ngModel)]="form.discount_type">
          <option value="PERCENTAGE">PERCENTAGE (%)</option>
          <option value="FIXED_USD">FIXED_USD ($)</option>
        </select>
        <input class="input" type="number" step="0.5" name="value" [(ngModel)]="form.discount_value" placeholder="Value" required />
        <input class="input" type="datetime-local" name="starts_at" [(ngModel)]="form.starts_at" required />
        <input class="input" type="datetime-local" name="ends_at" [(ngModel)]="form.ends_at" required />
        <button class="btn btn-primary" type="submit">Create Promo</button>
      </form>
      @if (msg()) { <p class="feedback">{{ msg() }}</p> }
    </div>

    <div class="card">
      <table>
        <thead><tr><th>Code</th><th>Name</th><th>Discount</th><th>Used</th><th>Status</th></tr></thead>
        <tbody>
          @for (p of promotions(); track p.id) {
            <tr>
              <td><strong>{{ p.code }}</strong></td>
              <td>{{ p.name }}</td>
              <td>{{ p.discount_type === 'PERCENTAGE' ? p.discount_value + '%' : '$' + p.discount_value }}</td>
              <td>{{ p.used_count }} / {{ p.max_total_uses ?? '∞' }}</td>
              <td><span class="badge" [class.badge-success]="p.is_active" [class.badge-muted]="!p.is_active">{{ p.is_active ? 'ACTIVE' : 'PAUSED' }}</span></td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  `,
  styles: [`
    h2 { margin-top: 0; }
    .form-card { margin-bottom: 1.25rem; }
    .form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 0.7rem; }
    .feedback { color: var(--accent-gold); margin: 0.7rem 0 0; font-size: 0.85rem; }
  `],
})
export class PromotionsComponent implements OnInit {
  private readonly api = inject(CineflowApiService);

  promotions = signal<any[]>([]);
  msg = signal<string | null>(null);
  form = { code: '', name: '', discount_type: 'PERCENTAGE', discount_value: 15, starts_at: '', ends_at: '' };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/admin/promotions');
    this.promotions.set(res.data);
  }

  async create(): Promise<void> {
    this.msg.set(null);
    try {
      await this.api.post('/admin/promotions', this.form);
      this.msg.set('Promotion created.');
      await this.load();
    } catch (err: any) {
      this.msg.set(err?.error?.message ?? 'Failed to create promotion.');
    }
  }
}

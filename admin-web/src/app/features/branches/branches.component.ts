import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-branches',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Cinema Branches</h2>
    @if (auth.hasPermission('branches.manage')) {
      <div class="card form-card">
        <h3>Create Cinema Branch (Super Admin)</h3>
        <form class="form-grid" (ngSubmit)="create()">
          <input class="input" name="code" [(ngModel)]="form.code" placeholder="Code (CF-SR-01)" required />
          <input class="input" name="name" [(ngModel)]="form.name" placeholder="Branch Name" required />
          <input class="input" name="city" [(ngModel)]="form.city" placeholder="City" required />
          <input class="input" name="address" [(ngModel)]="form.address" placeholder="Street Address" required />
          <button class="btn btn-primary" type="submit">Add Branch</button>
        </form>
        @if (msg()) { <p class="feedback">{{ msg() }}</p> }
      </div>
    }

    <div class="card">
      <table>
        <thead><tr><th>Code</th><th>Name</th><th>City</th><th>Address</th><th>Status</th></tr></thead>
        <tbody>
          @for (b of branches(); track b.id) {
            <tr>
              <td><strong>{{ b.code }}</strong></td>
              <td>{{ b.name }}</td>
              <td>{{ b.city }}</td>
              <td>{{ b.address }}</td>
              <td><span class="badge badge-success">{{ b.is_active ? 'ACTIVE' : 'INACTIVE' }}</span></td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  `,
  styles: [`
    h2 { margin-top: 0; }
    .form-card { margin-bottom: 1.25rem; }
    .form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 0.75rem; }
    .feedback { color: var(--accent-gold); margin: 0.75rem 0 0; font-size: 0.85rem; }
  `],
})
export class BranchesComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  branches = signal<any[]>([]);
  msg = signal<string | null>(null);
  form = { code: '', name: '', city: 'Phnom Penh', address: '' };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/branches');
    this.branches.set(res.data);
  }

  async create(): Promise<void> {
    this.msg.set(null);
    try {
      await this.api.post('/admin/branches', this.form);
      this.form = { code: '', name: '', city: 'Phnom Penh', address: '' };
      this.msg.set('Branch created successfully.');
      await this.load();
    } catch (err: any) {
      this.msg.set(err?.error?.message ?? 'Could not create branch.');
    }
  }
}

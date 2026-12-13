import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-staff',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Staff & Role-Based Access Control</h2>
    <div class="card form-card">
      <h3>Create Staff Account</h3>
      <form class="form-grid" (ngSubmit)="create()">
        <input class="input" name="full_name" [(ngModel)]="form.full_name" placeholder="Full Name" required />
        <input class="input" type="email" name="email" [(ngModel)]="form.email" placeholder="Email" required />
        <input class="input" type="password" name="password" [(ngModel)]="form.password" placeholder="Initial Password (min 8)" required />
        <select name="role_slug" [(ngModel)]="form.role_slug">
          <option value="ticket_staff">Ticket Staff</option>
          <option value="cashier">Cashier</option>
          <option value="booking_manager">Booking Manager</option>
          @if (auth.user()?.roles?.includes('super_admin')) {
            <option value="cinema_admin">Cinema Admin</option>
            <option value="movie_manager">Movie Manager</option>
          }
        </select>
        @if (auth.user()?.roles?.includes('super_admin')) {
          <select name="branch" [(ngModel)]="form.cinema_branch_id">
            <option [ngValue]="null">Global (No Branch)</option>
            @for (b of branches(); track b.id) { <option [value]="b.id">{{ b.name }}</option> }
          </select>
        }
        <button class="btn btn-primary" type="submit">Create Staff</button>
      </form>
      @if (msg()) { <p class="feedback">{{ msg() }}</p> }
    </div>

    <div class="card">
      <table>
        <thead><tr><th>Name</th><th>Email</th><th>Roles</th><th>Branch</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>
          @for (s of staff(); track s.id) {
            <tr>
              <td><strong>{{ s.full_name }}</strong></td>
              <td>{{ s.email }}</td>
              <td><span class="badge badge-warning">{{ s.roles?.join(', ') }}</span></td>
              <td>{{ s.branch?.name ?? 'Global' }}</td>
              <td><span class="badge" [class.badge-success]="s.status === 'ACTIVE'" [class.badge-danger]="s.status !== 'ACTIVE'">{{ s.status }}</span></td>
              <td>
                <button class="btn btn-secondary" (click)="toggleStatus(s)">
                  {{ s.status === 'ACTIVE' ? 'Suspend' : 'Activate' }}
                </button>
              </td>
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
export class StaffComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  staff = signal<any[]>([]);
  branches = signal<any[]>([]);
  msg = signal<string | null>(null);
  form: { full_name: string; email: string; password: string; role_slug: string; cinema_branch_id: number | null } = {
    full_name: '',
    email: '',
    password: '',
    role_slug: 'ticket_staff',
    cinema_branch_id: null,
  };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const [stRes, brRes] = await Promise.all([
      this.api.get<any[]>('/admin/staff'),
      this.api.get<any[]>('/branches'),
    ]);
    this.staff.set(stRes.data);
    this.branches.set(brRes.data);
  }

  async create(): Promise<void> {
    this.msg.set(null);
    try {
      await this.api.post('/admin/staff', this.form);
      this.form = { full_name: '', email: '', password: '', role_slug: 'ticket_staff', cinema_branch_id: null };
      this.msg.set('Staff account created & audit log recorded.');
      await this.load();
    } catch (err: any) {
      this.msg.set(err?.error?.message ?? 'Failed to create staff.');
    }
  }

  async toggleStatus(user: any): Promise<void> {
    const nextStatus = user.status === 'ACTIVE' ? 'SUSPENDED' : 'ACTIVE';
    await this.api.patch(`/admin/staff/${user.id}`, { status: nextStatus });
    await this.load();
  }
}

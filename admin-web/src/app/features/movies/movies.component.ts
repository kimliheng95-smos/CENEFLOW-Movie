import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-movies',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="header-row">
      <h2>Movies & Genres Management ({{ movies().length }})</h2>
      <div class="filters">
        <select [(ngModel)]="statusFilter" (ngModelChange)="load()">
          <option value="">All Statuses</option>
          <option value="NOW_SHOWING">NOW_SHOWING</option>
          <option value="COMING_SOON">COMING_SOON</option>
          <option value="ENDED">ENDED</option>
        </select>
      </div>
    </div>

    @if (auth.hasPermission('movies.manage')) {
      <div class="card form-card">
        <h3>Add New Movie</h3>
        <form class="form-grid" (ngSubmit)="create()">
          <input class="input" name="title" [(ngModel)]="form.title" placeholder="Title" required />
          <input class="input" name="title_km" [(ngModel)]="form.title_km" placeholder="Khmer Title (optional)" />
          <input class="input" name="poster_url" [(ngModel)]="form.poster_url" placeholder="Poster Image URL (https://...)" />
          <input class="input" type="number" name="duration" [(ngModel)]="form.duration_minutes" placeholder="Runtime (min)" required />
          <select name="age_rating" [(ngModel)]="form.age_rating">
            <option value="G">G</option>
            <option value="PG">PG</option>
            <option value="PG-13">PG-13</option>
            <option value="R">R</option>
          </select>
          <select name="status" [(ngModel)]="form.status">
            <option value="NOW_SHOWING">NOW_SHOWING</option>
            <option value="COMING_SOON">COMING_SOON</option>
            <option value="ENDED">ENDED</option>
          </select>
          <button class="btn btn-primary" type="submit">Add Movie</button>
        </form>
        @if (msg()) { <p class="feedback">{{ msg() }}</p> }
      </div>
    }

    <div class="card">
      <table>
        <thead><tr><th>Poster</th><th>Title</th><th>Runtime</th><th>Rating</th><th>Status</th><th>Action</th></tr></thead>
        <tbody>
          @for (m of movies(); track m.id) {
            <tr>
              <td>
                @if (m.poster_url) {
                  <img [src]="m.poster_url" [alt]="m.title" class="poster-thumb" />
                }
              </td>
              <td>
                <strong>{{ m.title }}</strong>
                @if (m.title_km) { <br><small style="color:var(--accent-gold)">{{ m.title_km }}</small> }
                <br><small style="color:var(--text-secondary)">{{ m.slug }}</small>
              </td>
              <td>{{ m.duration_minutes }} min</td>
              <td>{{ m.age_rating }}</td>
              <td>
                <span class="badge"
                  [class.badge-success]="m.status === 'NOW_SHOWING'"
                  [class.badge-warning]="m.status === 'COMING_SOON'"
                  [class.badge-muted]="m.status === 'ENDED'">
                  {{ m.status }}
                </span>
              </td>
              <td>
                @if (auth.hasPermission('movies.manage')) {
                  <button class="btn btn-danger" (click)="archive(m.id)">Archive</button>
                }
              </td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  `,
  styles: [`
    .header-row { display: flex; justify-content: space-between; align-items: center; margin-bottom: 1rem; gap: 1rem; flex-wrap: wrap; }
    h2 { margin: 0; }
    .filters { min-width: 180px; }
    .form-card { margin-bottom: 1.25rem; }
    .form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 0.7rem; }
    .feedback { color: var(--accent-gold); margin: 0.7rem 0 0; font-size: 0.85rem; }
    .poster-thumb { width: 42px; height: 60px; object-fit: cover; border-radius: 6px; border: 1px solid var(--border-subtle); }
  `],
})
export class MoviesComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  movies = signal<any[]>([]);
  msg = signal<string | null>(null);
  statusFilter = '';
  form = { title: '', title_km: '', poster_url: '', duration_minutes: 120, age_rating: 'PG-13', status: 'NOW_SHOWING' };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/movies', { per_page: 50, status: this.statusFilter || undefined });
    this.movies.set(res.data);
  }

  async create(): Promise<void> {
    this.msg.set(null);
    const payload: Record<string, any> = { ...this.form };
    if (!payload['poster_url']) delete payload['poster_url'];
    await this.api.post('/admin/movies', payload);
    this.form = { title: '', title_km: '', poster_url: '', duration_minutes: 120, age_rating: 'PG-13', status: 'NOW_SHOWING' };
    this.msg.set('Movie created.');
    await this.load();
  }

  async archive(id: number): Promise<void> {
    await this.api.delete(`/admin/movies/${id}`);
    await this.load();
  }
}

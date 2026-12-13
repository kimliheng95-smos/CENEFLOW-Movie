import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

interface GridCell {
  row_label: string;
  seat_number: number;
  seat_code: string;
  row_index: number;
  col_index: number;
  seat_type: 'STANDARD' | 'VIP' | 'COUPLE';
}

@Component({
  selector: 'app-theaters',
  standalone: true,
  imports: [FormsModule],
  template: `
    <h2>Theaters & Interactive Seat Layout Designer</h2>
    <div class="two-col">
      <div class="card">
        <h3>Create Theater</h3>
        <form class="stack" (ngSubmit)="createTheater()">
          <input class="input" name="name" [(ngModel)]="form.name" placeholder="Hall Name (e.g. Hall 2 Dolby)" required />
          <select name="screen_type" [(ngModel)]="form.screen_type">
            <option value="2D">2D</option>
            <option value="3D">3D</option>
            <option value="IMAX">IMAX</option>
            <option value="VIP_HALL">VIP Hall</option>
          </select>
          <div class="row-two">
            <input class="input" type="number" name="rows" [(ngModel)]="form.total_rows" min="1" max="20" placeholder="Rows" />
            <input class="input" type="number" name="cols" [(ngModel)]="form.total_cols" min="1" max="24" placeholder="Cols" />
          </div>
          <button class="btn btn-primary" type="submit">Create Theater</button>
        </form>
        @if (statusMsg()) { <p class="feedback">{{ statusMsg() }}</p> }

        <h3 style="margin-top:1.5rem">Existing Theaters</h3>
        <table>
          <thead><tr><th>Name</th><th>Format</th><th>Grid</th><th>Action</th></tr></thead>
          <tbody>
            @for (t of theaters(); track t.id) {
              <tr>
                <td>{{ t.name }}</td>
                <td><span class="badge badge-muted">{{ t.screen_type }}</span></td>
                <td>{{ t.total_rows }}x{{ t.total_cols }} ({{ t.seats_count ?? 0 }} seats)</td>
                <td><button class="btn btn-secondary" (click)="openDesigner(t)">Edit Layout</button></td>
              </tr>
            }
          </tbody>
        </table>
      </div>

      <div class="card">
        <h3>Seat Map Builder {{ selectedTheater() ? '- ' + selectedTheater().name : '' }}</h3>
        @if (selectedTheater()) {
          <p class="sub">Click any seat tile to cycle tier: <strong>STANDARD → VIP → COUPLE</strong></p>
          <div class="grid-preview">
            @for (row of gridRows(); track $index) {
              <div class="seat-row">
                @for (cell of row; track cell.seat_code) {
                  <button type="button" class="seat-cell" [class]="cell.seat_type.toLowerCase()" (click)="cycleTier(cell)">
                    {{ cell.seat_code }}
                  </button>
                }
              </div>
            }
          </div>
          <div class="legend">
            <span class="badge badge-muted">STANDARD (1.0x)</span>
            <span class="badge badge-warning">VIP (1.35x)</span>
            <span class="badge badge-danger">COUPLE (2.0x)</span>
          </div>
          <button class="btn btn-success full" (click)="saveLayout()">Save Seat Layout</button>
        } @else {
          <p class="sub">Select a theater on the left to customize its seat layout grid.</p>
        }
      </div>
    </div>
  `,
  styles: [`
    h2 { margin-top: 0; }
    .two-col { display: grid; grid-template-columns: repeat(auto-fit, minmax(360px, 1fr)); gap: 1rem; }
    .stack { display: grid; gap: 0.7rem; }
    .row-two { display: grid; grid-template-columns: 1fr 1fr; gap: 0.6rem; }
    .sub { color: var(--text-secondary); font-size: 0.85rem; }
    .feedback { color: var(--accent-gold); font-size: 0.85rem; }
    .grid-preview { display: grid; gap: 0.4rem; margin: 1rem 0; overflow-x: auto; }
    .seat-row { display: flex; gap: 0.35rem; }
    .seat-cell {
      width: 42px; height: 34px; border-radius: 6px; border: 1px solid var(--border-subtle);
      color: var(--text-primary); font-size: 0.72rem; font-weight: 700; cursor: pointer;
    }
    .seat-cell.standard { background: #334155; }
    .seat-cell.vip { background: #78350f; border-color: var(--accent-gold); }
    .seat-cell.couple { background: #831843; border-color: #ec4899; }
    .legend { display: flex; gap: 0.5rem; margin-bottom: 1rem; flex-wrap: wrap; }
    .full { width: 100%; }
  `],
})
export class TheatersComponent implements OnInit {
  private readonly api = inject(CineflowApiService);

  theaters = signal<any[]>([]);
  selectedTheater = signal<any>(null);
  gridRows = signal<GridCell[][]>([]);
  statusMsg = signal<string | null>(null);

  form = { name: '', screen_type: '2D', total_rows: 5, total_cols: 8 };

  async ngOnInit(): Promise<void> {
    await this.load();
  }

  async load(): Promise<void> {
    const res = await this.api.get<any[]>('/admin/theaters');
    this.theaters.set(res.data);
  }

  async createTheater(): Promise<void> {
    this.statusMsg.set(null);
    try {
      await this.api.post('/admin/theaters', this.form);
      this.form = { name: '', screen_type: '2D', total_rows: 5, total_cols: 8 };
      this.statusMsg.set('Theater created.');
      await this.load();
    } catch (err: any) {
      this.statusMsg.set(err?.error?.message ?? 'Failed to create theater.');
    }
  }

  async openDesigner(theater: any): Promise<void> {
    const res = await this.api.get<any>(`/admin/theaters/${theater.id}`);
    const full = res.data;
    this.selectedTheater.set(full);

    const existing = new Map<string, any>();
    for (const s of full.seats ?? []) {
      existing.set(`${s.row_index}:${s.col_index}`, s);
    }

    const rows: GridCell[][] = [];
    for (let r = 0; r < full.total_rows; r++) {
      const rowLabel = String.fromCharCode(65 + r);
      const row: GridCell[] = [];
      for (let c = 0; c < full.total_cols; c++) {
        const hit = existing.get(`${r}:${c}`);
        row.push({
          row_label: rowLabel,
          seat_number: c + 1,
          seat_code: `${rowLabel}${c + 1}`,
          row_index: r,
          col_index: c,
          seat_type: hit?.seat_type ?? 'STANDARD',
        });
      }
      rows.push(row);
    }
    this.gridRows.set(rows);
  }

  cycleTier(cell: GridCell): void {
    const next: Record<GridCell['seat_type'], GridCell['seat_type']> = {
      STANDARD: 'VIP',
      VIP: 'COUPLE',
      COUPLE: 'STANDARD',
    };
    cell.seat_type = next[cell.seat_type];
  }

  async saveLayout(): Promise<void> {
    const t = this.selectedTheater();
    if (!t) return;
    const seats = this.gridRows().flat();
    await this.api.put(`/admin/theaters/${t.id}/seats/layout`, { seats });
    this.statusMsg.set(`Saved ${seats.length} seats for ${t.name}.`);
    await this.load();
  }
}

import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { JsonPipe } from '@angular/common';
import { AuthService } from '../../core/services/auth.service';
import { CineflowApiService } from '../../core/services/cineflow-api.service';

@Component({
  selector: 'app-audit-settings',
  standalone: true,
  imports: [FormsModule, JsonPipe],
  template: `
    <h2>Audit Logs & System Settings</h2>
    @if (auth.hasPermission('settings.manage')) {
      <div class="card" style="margin-bottom:1.25rem">
        <h3>Runtime System Settings (Super Admin)</h3>
        <table>
          <thead><tr><th>Key</th><th>Value</th><th>Description</th><th>Action</th></tr></thead>
          <tbody>
            @for (s of settings(); track s.key) {
              <tr>
                <td><code>{{ s.key }}</code></td>
                <td><input class="input" [(ngModel)]="s.value" /></td>
                <td style="color:var(--text-secondary)">{{ s.description }}</td>
                <td><button class="btn btn-primary" (click)="saveSetting(s)">Save</button></td>
              </tr>
            }
          </tbody>
        </table>
      </div>
    }

    <div class="card">
      <h3>Immutable Audit Trail</h3>
      <table>
        <thead><tr><th>Action</th><th>Entity</th><th>Actor</th><th>Changes</th><th>Time (UTC)</th></tr></thead>
        <tbody>
          @for (a of logs(); track a.id) {
            <tr>
              <td><span class="badge badge-warning">{{ a.action }}</span></td>
              <td>{{ a.entity_type }} #{{ a.entity_id }}</td>
              <td>{{ a.actor?.email ?? 'System' }}</td>
              <td><small><code>{{ a.new_values_json | json }}</code></small></td>
              <td>{{ a.created_at }}</td>
            </tr>
          }
        </tbody>
      </table>
    </div>
  `,
  styles: [`h2 { margin-top: 0; }`],
})
export class AuditSettingsComponent implements OnInit {
  readonly auth = inject(AuthService);
  private readonly api = inject(CineflowApiService);

  settings = signal<any[]>([]);
  logs = signal<any[]>([]);

  async ngOnInit(): Promise<void> {
    const logRes = await this.api.get<any[]>('/admin/audit-logs');
    this.logs.set(logRes.data);

    if (this.auth.hasPermission('settings.manage')) {
      const setRes = await this.api.get<any[]>('/admin/settings');
      this.settings.set(setRes.data);
    }
  }

  async saveSetting(setting: any): Promise<void> {
    await this.api.patch('/admin/settings', {
      settings: [{ key: setting.key, value: String(setting.value) }],
    });
    const logRes = await this.api.get<any[]>('/admin/audit-logs');
    this.logs.set(logRes.data);
  }
}

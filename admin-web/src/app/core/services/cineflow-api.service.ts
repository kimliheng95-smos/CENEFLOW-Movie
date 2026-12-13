import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { environment } from '../../../environments/environment';
import { ApiResponseEnvelope } from '../models/api.models';

@Injectable({ providedIn: 'root' })
export class CineflowApiService {
  private readonly http = inject(HttpClient);
  private readonly base = environment.apiBaseUrl;

  async get<T>(path: string, params?: Record<string, string | number | undefined | null>): Promise<ApiResponseEnvelope<T>> {
    let httpParams = new HttpParams();
    if (params) {
      for (const [k, v] of Object.entries(params)) {
        if (v !== undefined && v !== null && v !== '') {
          httpParams = httpParams.set(k, String(v));
        }
      }
    }
    return firstValueFrom(this.http.get<ApiResponseEnvelope<T>>(`${this.base}${path}`, { params: httpParams }));
  }

  async post<T>(path: string, body: unknown = {}): Promise<ApiResponseEnvelope<T>> {
    return firstValueFrom(this.http.post<ApiResponseEnvelope<T>>(`${this.base}${path}`, body));
  }

  async put<T>(path: string, body: unknown = {}): Promise<ApiResponseEnvelope<T>> {
    return firstValueFrom(this.http.put<ApiResponseEnvelope<T>>(`${this.base}${path}`, body));
  }

  async patch<T>(path: string, body: unknown = {}): Promise<ApiResponseEnvelope<T>> {
    return firstValueFrom(this.http.patch<ApiResponseEnvelope<T>>(`${this.base}${path}`, body));
  }

  async delete<T>(path: string): Promise<ApiResponseEnvelope<T>> {
    return firstValueFrom(this.http.delete<ApiResponseEnvelope<T>>(`${this.base}${path}`));
  }
}

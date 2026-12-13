export interface AuthUser {
  id: number;
  uuid: string;
  full_name: string;
  email: string;
  cinema_branch_id: number | null;
  branch?: { id: number; code: string; name: string; timezone: string } | null;
  roles: string[];
  permissions: string[];
}

export interface ApiResponseEnvelope<T> {
  success: boolean;
  message: string;
  data: T;
  meta?: Record<string, any>;
  error_code?: string;
  errors?: Record<string, any>;
}

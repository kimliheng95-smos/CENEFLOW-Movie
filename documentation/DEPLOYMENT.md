# CINEFLOW — Deployment, Monitoring & Disaster Recovery Guide

- **Document Version:** `1.0.0`
- **Scope:** Local Development, Staging, Production (Nginx + TLS + Laravel + MySQL + Redis + Reverb + Flutter + Angular)

---

## 1. Environment Separation (Phase 12.2)

| Environment | Purpose | Queue / Cache | Broadcast | Payment Mode |
| :--- | :--- | :--- | :--- | :--- |
| **Local** | Developer machine (XAMPP/MariaDB/MySQL) | `database` | `log` | `sandbox` |
| **Development** | Team integration testing | `redis` | `reverb` | `sandbox` |
| **Staging** | Pre-production verification with real TLS | `redis` | `reverb` | `bakong` (test merchant) |
| **Production** | Live customer traffic | `redis` | `reverb` | `bakong` (live merchant, sandbox disabled) |

> **Rule:** Never commit `.env` files, API secrets, webhook signing secrets, or database credentials to Git.

---

## 2. Production Infrastructure Stack (Phase 12.1)

- **Reverse Proxy & TLS:** [deploy/nginx-cineflow.conf](../deploy/nginx-cineflow.conf) (HTTPS enforced, HSTS, Angular SPA + `/api/v1` PHP-FPM + `/app` Reverb WSS proxy)
- **Daemons & Workers:** [deploy/supervisor-cineflow.conf](../deploy/supervisor-cineflow.conf) (`cineflow-worker`, `cineflow-scheduler` running `cineflow:release-expired-holds`, `cineflow-reverb`)
- **CI/CD Pipeline:** [.github/workflows/ci-cd.yml](../.github/workflows/ci-cd.yml)
  - Pull requests & pushes trigger automated **Laravel Pint + PHPUnit**, **Flutter analyze + tests**, and **Angular Vitest + production build**.
  - Production deploys on `main` require manual approval in GitHub Environments.

---

## 3. Monitoring & Alerting (Phase 13.2)

| Metric / Signal | Tooling / Source | Alert Threshold |
| :--- | :--- | :--- |
| API 5xx Exceptions & Crashes | Sentry + Laravel Logs | Any 5xx spike or crash |
| Queue / Job Failures | `failed_jobs` table + Supervisor | `> 0` failed payment/notification jobs |
| Payment Reconciliation Lag | `payment_webhooks` + `payments` (`PENDING` > 10m) | Alert Cashier/Ops immediately |
| Seat Lock Contention | `SEAT_ALREADY_RESERVED` / InnoDB lock waits | Monitor p95 query latency `< 300ms` |
| Failed Logins & Auth | `401`/`429` logs on `/api/v1/auth/login` | Brute-force threshold trigger |
| Server Resources | CPU / RAM / Disk / MySQL connections | CPU `> 80%` or Disk `> 85%` |

---

## 4. Backup, Disaster Recovery & Maintenance (Phase 13.3–13.4)

- **Automated Daily Encrypted Backups:** [deploy/backup-and-restore.sh](../deploy/backup-and-restore.sh) runs `mysqldump --single-transaction`, compresses (`gzip`), encrypts with GPG, and pushes off-server.
- **Recovery Targets:**
  - **RPO (Recovery Point Objective):** `<= 24 hours` with daily snapshots (or `<= 5 minutes` when MySQL binary log PITR is enabled in production).
  - **RTO (Recovery Time Objective):** `<= 60 minutes` from backup + automated deployment rollback.
- **Restore Verification Dry-Run:**
  ```bash
  gpg --decrypt cineflow_YYYYMMDD.sql.gz.gpg | gunzip | mysql -u root cineflow_restore_verify
  ```
- **Maintenance Cadence:**
  - **Daily:** Check server health (`/api/v1/health`), payment exceptions, failed jobs.
  - **Weekly:** Review `audit_logs`, `ticket_scans` rejections, and slow query logs.
  - **Monthly:** Composer/npm/Flutter dependency security updates (`composer audit`, `npm audit`).
  - **Quarterly:** Execute full database backup restore drill & load test benchmark.
  - **Annually:** Architecture, SSL/key rotation, and infrastructure scaling review.

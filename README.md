# MediCAB

[![CI](https://github.com/beraabd/medicab/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/beraabd/medicab/actions/workflows/ci.yml?query=branch%3Amain)

_100% Local AI-Assisted Medical Practice Management System — Built for Moroccan General Medicine Clinics_

---

## Overview

**MediCAB** is an integrated information system for a general medicine clinic in Morocco. It manages the entire patient and clinic workflow — **patients, medical records, agenda & waiting room, consultations, PDF prescriptions & certificates, AMO/CNSS billing, dashboards, append-only audit log**, and a **100% local AI assistant** (Ollama + Whisper) that drafts structured SOAP notes validated exclusively by the doctor.

Zero health data ever leaves the clinic's server (Moroccan Law 09-08), and the entire platform runs offline in one command (`make up`).

## Why MediCAB?

### 100% Local & Private AI Assistant

Generates structured SOAP drafts, patient summaries, and voice dictation (Whisper) completely offline via local Ollama (`ministral-3:3b`). Direct patient identifiers are masked before reaching the model, and every AI output stays a draft until explicitly validated by the doctor.

### End-to-End Clinical & Billing Workflow

Covers patient files, allergies & medical history, appointment scheduling with overlap constraints, waiting room queue, consultations, PDF prescriptions, AMO/CNSS billing, invoices, credit notes, and automated 18:00 email reminders (Celery).

### Hardened DevSecOps & Architecture

Strict role-based access control (Doctor, Secretary, Clinic Manager, Technical Admin), append-only PostgreSQL audit triggers, TLS via Nginx, isolated internal Docker networks (`internal: true`), non-root containers, and full CI/CD security scanning (`gitleaks`, `pip-audit`, `npm audit`, `Trivy`).

### Observability & Disaster Recovery

Optional **Prometheus + Grafana** monitoring stack (`make up MONITORING=1`) with p95 latency, AI metrics, and 6 alert rules, plus **AES-256 GPG encrypted backups** (`make backup`) and isolated restore verification (`make restore`).

### Modern Angular Frontend & Typed API Contract

Angular 21 UI with auto-generated TypeScript API client from Django's OpenAPI schema (`ng-openapi-gen`), verified on every PR against API drift.

---

## Built With

![Django](https://img.shields.io/badge/Django-092E20?style=for-the-badge&logo=django&logoColor=white)
![Django REST](https://img.shields.io/badge/Django_REST-A30000?style=for-the-badge&logo=django&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white)
![Python](https://img.shields.io/badge/Python_3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Angular](https://img.shields.io/badge/Angular_21-DD0031?style=for-the-badge&logo=angular&logoColor=white)
![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL_16-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-DC382D?style=for-the-badge&logo=redis&logoColor=white)
![Celery](https://img.shields.io/badge/Celery-37814A?style=for-the-badge&logo=celery&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?style=for-the-badge&logo=nginx&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![Ollama](https://img.shields.io/badge/Ollama-000000?style=for-the-badge&logo=ollama&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?style=for-the-badge&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-F46800?style=for-the-badge&logo=grafana&logoColor=white)
![Playwright](https://img.shields.io/badge/Playwright-2EAD33?style=for-the-badge&logo=playwright&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=github-actions&logoColor=white)

---

## Software Architecture

<p align="center">
  <img src="docs/assets/architecture.png" alt="MediCAB Software Architecture" width="900" />
</p>

- **Public entry point:** only **Nginx** exposes ports `80`/`443` (HTTPS TLS, security headers, serves Angular static assets and proxies `/api` to Django).
- **Internal Docker network (`internal: true`):** PostgreSQL 16, Redis, Django API, Celery `worker` + `beat`, FastAPI `ai-service`, and Mailpit are unreachable from outside.
- **Local AI (`ai-egress`):** `ai-service` communicates only with Django via `X-Service-Token` and reaches **Ollama** natively on the host (`ministral-3:3b`).

---

## Table of Contents

- [Overview](#overview)
- [Why MediCAB?](#why-medicab)
- [Built With](#built-with)
- [Software Architecture](#software-architecture)
- [Swagger API Documentation](#swagger-api-documentation)
- [Getting Started](#getting-started)
  - [Prerequisites](#prerequisites)
  - [Installation](#installation)
- [Usage & Environments](#usage--environments)
- [Demo Accounts](#demo-accounts)
- [Demo Videos](#demo-videos)
- [Monitoring & Backups](#monitoring--backups)
- [Reference Documentation](#reference-documentation)
- [Contributing](#contributing)

---

## Swagger API Documentation

The **MediCAB API** is documented with OpenAPI 3 / Swagger UI (`drf-spectacular`) and exports a typed Angular client (`make api-client`).

- **Swagger UI (DEV / Demo with `API_DOCS_ENABLED=true`):** `https://localhost/api/docs`
- **OpenAPI Schema:** `https://localhost/api/schema` (and committed at `backend/openapi.yaml`)
- **Health Endpoint:** `https://localhost/api/health`

_Disabled automatically in `PROD` unless `API_DOCS_ENABLED=true` is explicitly set._

---

## Getting Started

### Prerequisites

- **Docker** (Docker Desktop on Windows) and **make** (`winget install ezwinports.make` on Windows) — that is all you need to run the full stack.
- _(Optional, for local AI SOAP drafts)_ **Ollama** installed natively on the host + `ollama pull ministral-3:3b`.
- _(Optional, for running tests directly on the host)_ **Git**, **Python 3.12+**, **Node.js 24+**, and Pango (for WeasyPrint PDFs).

### Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/beraabd/medicab.git medicab
   cd medicab
   ```

2. **Build and launch the full stack**

   ```bash
   make up          # or `make up GPU=0` to skip CUDA libraries on CPU-only setups
   ```

   `make up` automatically creates `.env` from `.env.example`, generates random secrets (`DJANGO_SECRET_KEY`, `POSTGRES_PASSWORD`, `AI_SERVICE_TOKEN`, `BACKUP_PASSPHRASE`, `GRAFANA_ADMIN_PASSWORD`), builds all containers, and waits until every healthcheck is green.

3. **Load deterministic demo data**
   ```bash
   make seed
   ```

---

## Usage & Environments

MediCAB separates **DEV**, **TEST**, and **PROD** cleanly (see [`docs/environments.md`](docs/environments.md)):

| Command                | Environment           | Effect                                                                            |
| ---------------------- | --------------------- | --------------------------------------------------------------------------------- |
| `make dev`             | **DEV**               | Hot reload (`runserver`, `ng serve`, `uvicorn --reload`), Swagger ON              |
| `make test`            | **TEST**              | Isolated throwaway PostgreSQL (`127.0.0.1:55432`) + unit/API/infra/frontend tests |
| `make up`              | **PROD / Demo**       | Hardened Nginx HTTPS + Gunicorn, `DEBUG=False`, isolated internal networks        |
| `make up MONITORING=1` | **PROD + Monitoring** | Adds Prometheus + Grafana on `http://127.0.0.1:3000`                              |
| `make down`            | All                   | Stops all containers (keeps database volumes safe)                                |
| `make logs`            | All                   | Follows live container logs                                                       |
| `make e2e`             | **E2E**               | Runs Playwright end-to-end & `axe-core` accessibility tests                       |

### Access the application

| URL                            | Service                                                 |
| ------------------------------ | ------------------------------------------------------- |
| `https://localhost`            | MediCAB Web App (Angular + Django API over HTTPS)       |
| `https://localhost/api/health` | API Health Check                                        |
| `http://127.0.0.1:8025`        | Mailpit (dev/demo email inbox, loopback only)           |
| `http://127.0.0.1:3000`        | Grafana (when `MONITORING=1` is enabled, loopback only) |

---

## Demo Accounts

After running `make seed`, 200 fictitious patients, 3 months of appointments/consultations/billing, and 5 accounts are created.

Password for all demo accounts (`DEMO_PASSWORD` in `.env`, never for real production): **`Cabinet-AlAmal-Demo-2026`**

| Account                     | Role            |
| --------------------------- | --------------- |
| `dr.benali@medicab.test`    | Doctor          |
| `dr.elidrissi@medicab.test` | Doctor          |
| `secretariat@medicab.test`  | Secretary       |
| `responsable@medicab.test`  | Clinic Manager  |
| `admin@medicab.test`        | Technical Admin |

---

## Demo Videos

Watch MediCAB in action (hosted via GitHub Release assets to keep Git history lightweight):

- **Demo Video 1 — Application Walkthrough:** [Download / Watch `medicab-demo-1.mp4`](https://github.com/beraabd/medicab/releases/download/demo-assets/medicab-demo-1.mp4)
- **Demo Video 2 — Full Clinical & AI Flow:** [Download / Watch `medicab-demo-2.mp4`](https://github.com/beraabd/medicab/releases/download/demo-assets/medicab-demo-2.mp4)

---

## Monitoring & Backups

### Supervision (Prometheus + Grafana)

```bash
make up MONITORING=1
```

Open `http://127.0.0.1:3000` (user `admin`, password `GRAFANA_ADMIN_PASSWORD` in `.env`) → **MediCAB — Exploitation** dashboard (p95 read/write latency, 5xx error rate, AI SOAP/dictation metrics, backup age, and 6 Prometheus alert rules).

### Encrypted Backup & Disaster Recovery

```bash
make backup    # AES-256 GPG encrypted pg_dump + SHA-256 checksum in backups/
make restore   # Decrypts & restores into an isolated zero-network container and checks all row counts
```

---

## Reference Documentation

| Document                                                             | Description                                        |
| -------------------------------------------------------------------- | -------------------------------------------------- |
| [`docs/environments.md`](docs/environments.md)                       | DEV, TEST, and PROD environments & isolation       |
| [`docs/guide-installation.md`](docs/guide-installation.md)           | Step-by-step installation guide                    |
| [`docs/guide-utilisateur.md`](docs/guide-utilisateur.md)             | User guide by role with screenshots                |
| [`docs/cahier-des-charges.md`](docs/cahier-des-charges.md)           | Project requirements (EF, RG, ENF, IA, CA)         |
| [`docs/DECISIONS.md`](docs/DECISIONS.md)                             | Binding architectural clarifications (D-01 → D-69) |
| [`docs/adr/`](docs/adr/)                                             | Architecture Decision Records                      |
| [`docs/uml/`](docs/uml/README.md)                                    | UML diagrams & relational schema                   |
| [`docs/backup-restore.md`](docs/backup-restore.md)                   | Backup & disaster recovery procedure (RTO < 1 h)   |
| [`docs/reports/rapport-recette.md`](docs/reports/rapport-recette.md) | Final acceptance report                            |

---

## Contributing

Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) before opening a Pull Request:

1. Create a short branch from `main` (`git switch -c feat/my-feature`)
2. Follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat(...)`, `fix(...)`, `docs(...)`, `ci(...)`)
3. Never commit secrets, `.env`, or real patient data (`gitleaks` scans the full history)
4. Open a Pull Request → wait for **1 teammate approval** + green CI → **Squash and merge**

---

**MediCAB** — _Secure, Offline-First, AI-Assisted Clinic Management_

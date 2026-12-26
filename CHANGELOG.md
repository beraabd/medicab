# Changelog

All notable changes to **MediCAB** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] — 2026-12-26

### Added

- **Backend (Django REST Framework + PostgreSQL 16 + Celery):** accounts & RBAC permissions, append-only audit log, clinic settings, patients & medical records, scheduling with overlap constraints, consultations, PDF prescriptions & certificates, AMO/CNSS billing, dashboards, and OpenAPI schema.
- **Frontend (Angular 21):** core shell, typed OpenAPI client (`ng-openapi-gen`), design system, reusable UI components, and clinical business screens.
- **Local AI (FastAPI + Ollama + Whisper):** 100% offline SOAP draft generation, patient summaries, voice dictation, PII masking in Django AI gateway, 40-case evaluation suite, and no-show prediction.
- **QA & Testing:** 193 Playwright end-to-end tests, `axe-core` accessibility checks, k6 load testing, Lighthouse CI, traceability matrix, and user guide.
- **DevOps & DevSecOps:**
  - Protected `main` branch (`protect-main`), `CODEOWNERS` (9 members), `CONTRIBUTING.md`, PR/Issue templates, Conventional Commits.
  - Isolated **DEV**, **TEST**, and **PROD** environments (`docs/environments.md`, `infra/env/*.env.example`, GitHub Environments with `prod` approval gate).
  - Hardened Docker & Docker Compose stack (`make up`, multi-stage Angular → Nginx HTTPS, non-root containers, 4 isolated networks, healthchecks).
  - 6-job GitHub Actions CI pipeline (`lint`, `test`, `api-contract`, `security`, `docker`, `e2e`) + tuned Dependabot.
  - Continuous Delivery workflows: `publish-ghcr.yml` (`ghcr.io/beraabd/medicab-*`) and `release.yml` (versioned tags + auto-generated GitHub Release).
  - Optional Prometheus + Grafana monitoring (`make up MONITORING=1`) and AES-256 encrypted backup/restore (`make backup` / `make restore`).

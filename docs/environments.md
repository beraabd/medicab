# MediCAB — Environnements DEV, TEST et PROD

Ce document décrit les trois environnements d’exécution de MediCAB (cahier des charges §12.1), leur isolation, leurs configurations et les commandes pour les démarrer et les vérifier.

```mermaid
flowchart LR
    DEV["DEV (make dev)<br/>Hot reload · config.settings.dev<br/>Swagger ON · Mailpit"] --> TEST["TEST / CI (make test + GitHub Actions)<br/>BD jetable :55432 · config.settings.test<br/>Tests unitaires, API, sécu, E2E"]
    TEST -->|"PR + 1 approbation + CI verte"| PROD["PROD / Recette (make up)<br/>Nginx HTTPS + Gunicorn · config.settings.prod<br/>DEBUG=False · Réseau interne · Monitoring"]
```

## 1. Comparaison des trois environnements

| Critère                   | DEV (Développement)                                         | TEST (Intégration / CI)                                       | PROD (Recette & Démonstration)                                                             |
| ------------------------- | ----------------------------------------------------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| **Commande**              | `make dev`                                                  | `make test` / GitHub Actions                                  | `make up` (ou `make up MONITORING=1`)                                                      |
| **Fichiers Compose**      | `compose.yaml` + `infra/compose/dev.yml`                    | `scripts/test-db.sh` + `infra/compose/ci.yml`                 | `compose.yaml` (+ `infra/compose/gpu.yml` si GPU)                                          |
| **Paramètres Django**     | `config.settings.dev`                                       | `config.settings.test`                                        | `config.settings.prod`                                                                     |
| **Modèle `.env`**         | [`infra/env/dev.env.example`](../infra/env/dev.env.example) | [`infra/env/test.env.example`](../infra/env/test.env.example) | [`infra/env/prod.env.example`](../infra/env/prod.env.example)                              |
| **Serveur Web / App**     | Django `runserver`, `ng serve`, `uvicorn --reload`          | `pytest` (4 workers) + `Vitest` + Playwright                  | Nginx (HTTPS) + Gunicorn (3 workers × 4 threads)                                           |
| **`DEBUG`**               | Configurable (`DJANGO_DEBUG`)                               | `False`                                                       | Toujours `False` (forcé dans `prod.py`, ENF-10)                                            |
| **Swagger (`/api/docs`)** | Activé par défaut                                           | Activé                                                        | Désactivé par défaut (`API_DOCS_ENABLED=false`)                                            |
| **Base de données**       | PostgreSQL 16 (volume `pgdata`)                             | PostgreSQL 16 jetable (`medicab-test-db`, `127.0.0.1:55432`)  | PostgreSQL 16 (volume `pgdata`, réseau `internal` seul)                                    |
| **Ports exposés**         | `80/443` (Nginx), `127.0.0.1:8025` (Mailpit)                | `127.0.0.1:55432` (BD de test uniquement)                     | `80/443` (Nginx), `127.0.0.1:8025` (Mailpit), `127.0.0.1:3000` (Grafana si `MONITORING=1`) |
| **Sauvegardes**           | Optionnelles                                                | Aucune (données jetables)                                     | Chiffrées AES-256 à la demande (`make backup` / `make restore`)                            |
| **Environnement GitHub**  | `dev` (libre)                                               | `test` (libre)                                                | `prod` (approbation DevOps + branche `main` uniquement)                                    |

## 2. Sécurité et isolation

- **Aucun secret dans Git (ENF-08) :** seuls les fichiers `.env.example` (sans secrets) sont committés. `make env` génère des valeurs aléatoires dans `.env` (ignoré par `.gitignore`) sans jamais écraser les valeurs existantes.
- **Isolation des bases de données :** l’environnement `TEST` utilise son propre conteneur PostgreSQL (`medicab-test-db` sur le port `55432`) afin que les tests automatisés ne modifient jamais les données de `DEV` ou `PROD`.
- **Isolation réseau en PROD (D-28, D-66) :**
  - `internal` (`internal: true`, sans accès Internet) : `backend`, `worker`, `beat`, `postgres`, `redis`, `ai-service`, `mailpit`.
  - `public` : seul `nginx` expose les ports `80`/`443` ; `mailpit` (`8025`) et `grafana` (`3000`) sont liés uniquement à `127.0.0.1`.
  - `metrics` (`internal: true`) : `prometheus` collecte `/metrics` de `backend` et `ai-service` sans aucun port publié.
  - `ai-egress` : permet uniquement à `ai-service` de joindre Ollama en local sur l’hôte (`host.docker.internal:11434`).
- **Protection de `prod` sur GitHub :** l’environnement GitHub `prod` exige l’approbation manuelle d’un membre DevOps (`@beraabd` ou `@lamzilyoussama`) et n’autorise les déploiements que depuis la branche protégée `main`.

## 3. Commandes de vérification par environnement

```bash
# DEV — pile avec rechargement à chaud
make dev                      # ou make dev GPU=0 (sans téléchargement CUDA)

# TEST — base de test isolée + suite de tests
make test-db                  # démarre medicab-test-db sur 127.0.0.1:55432
make test                     # tests backend, IA, infra et frontend

# PROD / Recette — pile durcie + données de démo + supervision + sauvegarde
make up MONITORING=1          # ou make up GPU=0 MONITORING=1
make seed                     # charge les données de démonstration fictives
make backup                   # crée une sauvegarde chiffrée dans backups/
make restore                  # restaure dans un conteneur isolé et vérifie les compteurs
```

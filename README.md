# Plataforma GPS Traccar — Infraestructura como Código y CI/CD (AVL Mobility Solutions)

Implementación completa de infraestructura reproducible, pipelines de integración/despliegue continuo con promoción inmutable por SHA, observabilidad con alertas y procedimientos de recuperación ante desastres para la plataforma GPS **Traccar 6.17.0** sobre **PostgreSQL 16**, ejecutada localmente con **Terraform** y **Floci** (costo \$0).

---

## 1. Arquitectura de la Solución

```mermaid
flowchart TB
    Dev[Desarrollador] -->|Pull Request| CI[GitHub Actions: CI<br/>fmt + validate + Checkov + Trivy]
    CI -->|Merge a main| Build[Build & Push GHCR<br/>Tag: github.sha]
    Build -->|Auto Deploy| DevEnv[Entorno DEV<br/>ECS :8081 / GPS :5056<br/>RDS dev-traccar-db]
    DevEnv -->|Promoción mismo SHA| UatEnv[Entorno UAT<br/>ECS :8082 / GPS :5057<br/>RDS uat-traccar-db]
    UatEnv -->|Aprobación Manual<br/>GitHub Environment| ProdEnv[Entorno PROD<br/>ECS :8080 / GPS :5055<br/>RDS prod-traccar-db]
    
    SM[(AWS Secrets Manager<br/>en Floci :4566)] -.->|Credenciales DB| DevEnv & UatEnv & ProdEnv
    ProdEnv -->|pg_dump| S3[(S3 Bucket<br/>traccar-prod-backups)]
    ProdEnv & UatEnv & DevEnv -->|Métricas y Logs| Obs[Observabilidad<br/>Prometheus + Loki + Grafana :3000]
```

### Aislamiento por Entorno (Un solo código modular en `infra/modules/`)

| Entorno | Puerto Web/API | Puerto GPS (OsmAnd) | Base de Datos RDS | Bucket Backups S3 | Cómputo ECS |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Dev** | `8081` | `5056` | `dev-traccar-db` (20 GB) | `traccar-dev-backups` | 256 CPU / 512 MB |
| **UAT** | `8082` | `5057` | `uat-traccar-db` (20 GB) | `traccar-uat-backups` | 512 CPU / 1024 MB |
| **Prod** | `8080` | `5055` | `prod-traccar-db` (50 GB) | `traccar-prod-backups` | 1024 CPU / 2048 MB |

---

## 2. Guía Rápida de Despliegue

### Prerrequisitos
* Docker Desktop activo con **Floci** escuchando en `http://localhost:4566` (`docker run -d -p 4566:4566 -v /var/run/docker.sock:/var/run/docker.sock floci/floci:latest`).
* Terraform `>= 1.9`.

### Despliegue por Ambiente (sin contraseñas en disco)
```powershell
cd infra/envs/prod
terraform init
\$env:TF_VAR_db_password = "TraccarProdPass2026!"
terraform apply -auto-approve
```
*(Repetir en `infra/envs/dev` y `infra/envs/uat` con sus respectivas variables de entorno).*

---

## 3. Operación: Observabilidad, Rollback y Backups

### Observabilidad y Alertas (`http://localhost:3000`)
```powershell
cd observability
docker compose -f docker-compose.obs.yml up -d
```
* **Dashboard:** Incluye disponibilidad (`probe_success`), consumo de memoria de contenedores (`container_memory_usage_bytes`) y logs centralizados vía **Loki/Promtail**.
* **Alerta:** Regla activa cuando `probe_success < 1` (simulada deteniendo el contenedor de Prod con `docker stop`).

### Rollback en menos de 5 minutos
```powershell
# Revertir servicio ECS a la revisión anterior de Task Definition
docker run --rm --network host -e AWS_ACCESS_KEY_ID=test -e AWS_SECRET_ACCESS_KEY=test -e AWS_DEFAULT_REGION=us-east-1 amazon/aws-cli --endpoint-url=http://localhost:4566 ecs update-service --cluster prod-traccar-cluster --service prod-traccar-service --task-definition prod-traccar:1 --force-new-deployment
```

### Backup a S3 y Restauración Probada
```powershell
# 1. Backup desde PostgreSQL RDS hacia S3 emulado en Floci
docker exec <CONTENEDOR_RDS_PROD> pg_dump -U traccar -d traccar -f /tmp/backup-prod.sql
docker cp <CONTENEDOR_RDS_PROD>:/tmp/backup-prod.sql ./backup-prod.sql
docker run --rm --network host -e AWS_ACCESS_KEY_ID=test -e AWS_SECRET_ACCESS_KEY=test -e AWS_DEFAULT_REGION=us-east-1 -v "\${PWD}:/backup" amazon/aws-cli --endpoint-url=http://localhost:4566 s3 cp /backup/backup-prod.sql s3://traccar-prod-backups/backup-prod.sql

# 2. Restauración en base de datos de validación
docker exec <CONTENEDOR_RDS_PROD> psql -U traccar -d postgres -c "CREATE DATABASE traccar_restored;"
docker exec <CONTENEDOR_RDS_PROD> psql -U traccar -d traccar_restored -f /tmp/backup-prod.sql
docker exec <CONTENEDOR_RDS_PROD> psql -U traccar -d traccar_restored -c "\dt"
```

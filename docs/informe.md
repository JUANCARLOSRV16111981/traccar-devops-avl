# Informe de Ejecución Técnica — Plataforma GPS Traccar
**Candidato:** Juan Carlos R. V. — Ingeniero DevOps / Infraestructura  
**Empresa:** AVL Mobility Solutions  
**Fecha:** 27 de noviembre de 2026  

---

## 1. Resumen y Tiempos Reales de Ejecución
Se implementó una plataforma completa de infraestructura como código (IaC), entrega continua (CI/CD), observabilidad y recuperación ante desastres para **Traccar 6.17.0** sobre **PostgreSQL 16**, operando en un entorno local de costo **\$0** mediante Docker Desktop, Terraform y **Floci**.

| Fase / Bloque Técnico | Tiempo Estimado | Tiempo Real | Resultado Clave |
| :--- | :---: | :---: | :--- |
| **1. Entorno base, Floci y red Docker** | 30 min | 35 min | Floci (`:4566`) operativo y validado vía API REST. |
| **2. IaC modular (Dev, UAT, Prod) + Secrets** | 60 min | 65 min | Módulos únicos en `infra/modules/`, 3 estados separados y Secrets Manager. |
| **3. Observabilidad y pruebas de alertas** | 45 min | 45 min | Prometheus, Blackbox, cAdvisor, Loki/Promtail y Grafana (`:3000`) con alerta `FIRING`. |
| **4. Pipelines CI/CD y control de versiones** | 60 min | 50 min | Workflows `ci.yml` (Checkov/Trivy) y `cd.yml` (promoción SHA + aprobación Prod). |
| **5. Documentación, bitácora y video** | 45 min | 40 min | `README.md`, `informe.md`, `bitacora-ia.md` y demostración en vivo. |
| **Total** | **240 min (4 h)** | **235 min** | **100 % de requisitos obligatorios (O1–O9) y bonus (B1–B3) cubiertos.** |

---

## 2. Decisiones Técnicas y Alternativas Adoptadas

1. **Inyección de configuración por variables de entorno en Traccar (`CONFIG_USE_ENVIRONMENT_VARIABLES=true`):**
   * *Decisión:* En lugar de sobreescribir el archivo `traccar.xml` dentro de la imagen (lo cual provocaba errores de arranque y rutas), se utilizó la imagen oficial `traccar/traccar:latest` habilitando la lectura dinámica de variables de entorno (`DATABASE_DRIVER`, `DATABASE_URL`, `DATABASE_USER`, `DATABASE_PASSWORD`).
   * *Resultado:* Traccar ejecutó automáticamente las migraciones Liquibase en PostgreSQL 16, creando las ~30 tablas (`tc_users`, `tc_devices`, `tc_positions`, etc.).

2. **Gestión de secretos mediante AWS Secrets Manager + lectura en tiempo de despliegue:**
   * *Decisión:* Debido a las limitaciones documentadas en emuladores locales para resolver bloques nativos `secrets` dentro de *Task Definitions* de ECS, se creó el secreto `${var.environment}/traccar/db-credentials` en Secrets Manager (Floci) y se consumió desde Terraform mediante `data.aws_secretsmanager_secret_version` marcando `container_definitions` como `sensitive`.
   * *Resultado:* Cero contraseñas almacenadas en archivos `.tfvars` o en el historial de Git.

3. **Aislamiento de 3 ambientes con un único código modular (`infra/modules/`):**
   * *Decisión:* Se parametrizaron puertos, capacidad de cómputo, almacenamiento y retención de backups en `terraform.tfvars` independientes (`dev`: `:8081`, `uat`: `:8082`, `prod`: `:8080`), manteniendo estados (`terraform.tfstate`) aislados por carpeta.

4. **Observabilidad integral con Prometheus + Loki + Grafana:**
   * *Decisión:* Para centralizar tanto métricas de disponibilidad (`probe_success` vía Blackbox Exporter) y consumo de recursos (`container_memory_usage_bytes` vía cAdvisor) como logs de contenedores (`{container=~"floci-aws-ecs.*"}` vía Promtail/Loki), se desplegó una pila ligera con reglas de alerta configuradas a 10 segundos para validar fallos en tiempo real.

---

## 3. Riesgos y Brechas al Migrar a AWS Real

| Dimensión | Implementación Local (Floci) | Riesgo en Producción | Mitigación Obligatoria en AWS Real |
| :--- | :--- | :--- | :--- |
| **Red y Perímetro** | Puertos mapeados en `localhost` (`8080`, `5055`). | Exposición directa de contenedores y tráfico HTTP sin cifrar. | Desplegar ECS Fargate y RDS en **subredes privadas (VPC)** detrás de un **ALB con HTTPS (ACM)** y *Security Groups* estrictos en el puerto `5432`. |
| **Identidad y Secretos** | Credenciales estáticas (`test`/`test`) y lectura vía Terraform `data`. | Posible exposición en el archivo `terraform.tfstate`. | Usar **IAM Task Execution Roles** para inyección nativa desde Secrets Manager con **rotación automática** y **OIDC** en GitHub Actions. |
| **Estado de Terraform** | `terraform.tfstate` local por entorno. | Corrupción o conflictos si trabajan varios ingenieros simultáneamente. | Migrar el backend a **S3 con versionamiento, cifrado KMS y bloqueo con DynamoDB**. |
| **Alta Disponibilidad** | Instancia única de ECS y RDS por ambiente. | Tiempo de inactividad ante caída de nodo o zona de disponibilidad. | Activar **RDS Multi-AZ**, backups automatizados entre regiones y **ECS Service Auto Scaling** en mínimo 2 zonas de disponibilidad. |
| **Runners de CI/CD** | Self-hosted runner persistente en estación local. | Persistencia de caché o credenciales entre ejecuciones. | Utilizar runners efímeros aislados dentro de la VPC privada de AWS. |

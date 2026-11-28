# Bitácora de Uso de Inteligencia Artificial — Prueba Técnica DevOps AVL

## 1. Prompts Clave Utilizados
1. *"A nivel ingeniero de infraestructura, ayúdame a diseñar la estructura modular en Terraform para desplegar Traccar y PostgreSQL en tres ambientes (Dev, UAT, Prod) usando Floci en Windows."*
2. *"¿Cómo configuro AWS Secrets Manager y conecto el contenedor ECS de Traccar con PostgreSQL RDS en Floci sin quemar contraseñas en el repositorio?"*
3. *"Genera los pipelines de GitHub Actions (ci.yml y cd.yml) con validación Terraform, Checkov, Trivy, promoción inmutable por SHA y aprobación manual para producción."*
4. *"Arma un stack ligero de observabilidad con Prometheus, Blackbox Exporter, Loki, Promtail y Grafana para monitorear disponibilidad, recursos y logs de los 3 entornos."*
5. *"Dame los comandos manuales en PowerShell para ejecutar backups de PostgreSQL hacia S3 en Floci, probar la restauración en otra base de datos y ejecutar rollback en ECS."*

---

## 2. Errores o Riesgos de la IA Detectados y Corregidos (Criterio Técnico)

### Error 1: Omisión de `sts_region` y endpoints completos en el Provider AWS hacia Floci
* **Qué generó inicialmente la IA:** Un bloque `provider "aws"` con solo el endpoint de `s3` y sin `sts_region`, asumiendo compatibilidad automática con el AWS SDK v2.
* **Impacto detectado:** Al ejecutar `terraform apply`, los recursos de ECS fallaron con `UnrecognizedClientException: The security token included in the request is invalid`, ya que Terraform intentaba autenticar contra AWS real.
* **Corrección aplicada:** Se validó primero la API de ECS de Floci mediante `Invoke-RestMethod` en PowerShell y se unificó `provider.tf` en los 3 entornos con `sts_region = "us-east-1"`, `s3_use_path_style = true` y todos los endpoints (`ecs`, `rds`, `s3`, `secretsmanager`, `logs`, `cloudwatch`) apuntando explícitamente a `http://localhost:4566`.

### Error 2: Montaje de volumen en Docker Compose antes de existir el archivo de configuración
* **Qué generó inicialmente la IA:** Un `docker-compose.obs.yml` que montaba `./promtail-config.yml:/etc/promtail/config.yml` sin haber creado previamente el archivo en disco.
* **Impacto detectado:** Docker Desktop en Windows creó automáticamente un directorio vacío llamado `promtail-config.yml`, provocando un fallo de arranque en todos los contenedores (`not a directory: Are you trying to mount a directory onto a file`).
* **Corrección aplicada:** Se eliminó el directorio generado por Docker (`Remove-Item -Recurse -Force`), se creó el archivo YAML limpio con la configuración de discovery del socket de Docker y se levantó exitosamente toda la pila de observabilidad.

### Error 3: Ubicación incorrecta de `dependabot.yml` y exclusión de binarios pesados en Git
* **Qué generó inicialmente la IA:** Sugirió crear `dependabot.yml` dentro de `.github/workflows/` y comandos `git add .` sin excluir previamente archivos `.zip` y `.pdf` presentes en el directorio de trabajo.
* **Impacto detectado:** VS Code marcó error de esquema en `dependabot.yml` y GitHub rechazó el `push` inicial (`GH001: Large files detected`) al intentar subir el instalador `traccar-windows-64-6.17.0.zip` (190 MB).
* **Corrección aplicada:** Se movió el archivo a `.github/dependabot.yml`, se actualizó `.gitignore` en la raíz excluyendo `*.zip`, `*.pdf`, `*.exe`, `*.sql` y `*.tfstate`, y se regeneró un historial limpio de Git con solo 9.21 KiB.

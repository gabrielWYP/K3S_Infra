# Engram Cloud en K3S

Despliegue de [Engram Cloud](https://github.com/Gentleman-Programming/engram) en el
clúster K3S de `gabo-vm-arm`: PostgreSQL 16 + `engram cloud serve`, con acceso
solo por Tailscale (sin ingress público de Traefik).

## Estructura

```
Engram_Cloud/
├── 00-storage/           # PVCs local-path (Postgres 5Gi + backups 1Gi)
├── 01-rbac/              # ServiceAccount sin token automontado
├── 02-config/            # ConfigMap no sensible
├── 03-workloads/         # Deployment de Postgres (Recreate) y de Engram Cloud
├── 04-networking/        # Services: Postgres ClusterIP + Cloud NodePort 31080
├── 05-operations/        # CronJob de backup diario con retención de 14 días
├── tests/                # Guardas estructurales sobre el render de Kustomize
└── kustomization.yaml
```

Workflows:

- `.github/workflows/validate-engram-cloud.yml` — render, guardas, kubeconform y yamllint en PRs.
- `.github/workflows/deploy-engram-cloud.yml` — reconcilia el Secret y aplica el release.

## Exposición: solo tailnet

El Load Balancer público de OCI reenvía cualquier `Host` a Traefik (30080) y
este clúster usa Traefik para las apps públicas. Para que Engram Cloud no sea
alcanzable desde internet, **no existe IngressRoute ni Middleware público**:

- El Service `engram-cloud` es `NodePort 31080`; el LB de OCI no reenvía a ese
  puerto y la VM no tiene IP pública.
- `tailscale serve` termina TLS en el tailnet (puerto 8443) y proxea a
  `http://127.0.0.1:31080` (Tailscale Serve solo acepta `localhost`/`127.0.0.1`).
- Los clientes siguen usando `https://gabo-vm-arm.tail1a6b27.ts.net:8443`.

No agregues un `IngressRoute` para este servicio sin una revisión de seguridad
explícita: el servidor guarda memoria personal y credenciales de proyecto.

## Imágenes fijadas

- `ghcr.io/gentleman-programming/engram@sha256:814834f0...a53a` — 3.9.0
  (el mismo digest que corría en Docker Compose). Imagen pública de GHCR; no
  requiere `imagePullSecrets`.
- `postgres:16-alpine@sha256:e7642ac3...2c93`.

Para actualizar, cambiá el digest en `03-workloads/` (y en el CronJob si cambia
Postgres) en un PR; el workflow valida y aplica el render.

## Secretos

El ConfigMap `engram-cloud-config` tiene solo valores no sensibles
(`POSTGRES_USER=engram`, `POSTGRES_DB=engram_cloud`, `ENGRAM_CLOUD_HOST`,
`ENGRAM_PORT=18080`, `ENGRAM_CLOUD_ALLOWED_PROJECTS=*`).

El Secret `engram-cloud-secrets` se reconcilia en cada deploy a partir de
secretos de GitHub del repositorio `gabrielWYP/K3S_Infra`:

| GitHub Secret | Clave en el Secret | Origen en `~/engram-cloud/.env` |
| --- | --- | --- |
| `KUBECONFIG_B64` | — (acceso al clúster) | ya configurado en el repo |
| `ENGRAM_POSTGRES_PASSWORD` | `POSTGRES_PASSWORD` | `POSTGRES_PASSWORD` |
| `ENGRAM_CLOUD_TOKEN` | `ENGRAM_CLOUD_TOKEN` | `ENGRAM_CLOUD_TOKEN` |
| `ENGRAM_CLOUD_ADMIN` | `ENGRAM_CLOUD_ADMIN` | `ENGRAM_CLOUD_ADMIN` |
| `ENGRAM_JWT_SECRET` | `ENGRAM_JWT_SECRET` | `ENGRAM_JWT_SECRET` |

`ENGRAM_DATABASE_URL` lo construye el workflow (URL-encodeando la contraseña)
apuntando al Service `engram-cloud-postgres:5432`. Para cargar los secretos
desde la VM:

```bash
scope=gabrielWYP/K3S_Infra
for pair in \
  ENGRAM_POSTGRES_PASSWORD:POSTGRES_PASSWORD \
  ENGRAM_CLOUD_TOKEN:ENGRAM_CLOUD_TOKEN \
  ENGRAM_CLOUD_ADMIN:ENGRAM_CLOUD_ADMIN \
  ENGRAM_JWT_SECRET:ENGRAM_JWT_SECRET; do
  secret_name="${pair%%:*}"
  env_key="${pair#*:}"
  grep -E "^${env_key}=" ~/engram-cloud/.env | cut -d= -f2- \
    | gh secret set -R "${scope}" "${secret_name}"
done
```

## Deploy

El workflow `Deploy Engram Cloud` corre en un runner `self-hosted` (el mismo
patrón que los demás deploys del repo). Se puede disparar a mano:

```bash
gh workflow run deploy-engram-cloud.yml -R gabrielWYP/K3S_Infra
```

Pasos internos: valida manifiestos, crea el namespace `engram-cloud`, reconcilia
`engram-cloud-secrets`, aplica `-k Engram_Cloud`, espera ambos rollouts, prueba
`/health` interno y `http://127.0.0.1:31080/health`, y avisa (sin fallar) si
`tailscale serve` todavía no apunta al NodePort.

Si no hay runner registrado en `K3S_Infra`, el deploy equivalente a mano es:

```bash
kubectl apply -k Engram_Cloud
kubectl -n engram-cloud rollout status deployment/engram-cloud-postgres --timeout=5m
kubectl -n engram-cloud rollout status deployment/engram-cloud --timeout=5m
kubectl -n engram-cloud run engram-health --rm --restart=Never \
  --image=curlimages/curl:8.16.0 --attach --quiet -- \
  --fail --silent --show-error http://engram-cloud.engram-cloud.svc.cluster.local:18080/health
```

(Requiere el namespace y el Secret ya creados; correr primero el workflow una
vez o replicar el paso "Reconcile runtime secret".)

## Cutover desde Docker Compose (una sola vez)

El compose actual usa el mismo binario 3.9.0 y una base `engram_cloud`. El
volumen de Docker no se monta directo en K3S: se migra con dump/restore.

```bash
# 1. Congelar escrituras del compose (dejar Postgres arriba para el dump).
docker compose -f ~/engram-cloud/docker-compose.yml stop cloud

# 2. Dump lógico de la base actual.
docker compose -f ~/engram-cloud/docker-compose.yml exec -T postgres \
  sh -ec 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' \
  > /tmp/engram_cloud-cutover.dump

# 3. Cargar el dump en Postgres del clúster (con la app escalada a cero).
kubectl -n engram-cloud scale deployment/engram-cloud --replicas=0
kubectl -n engram-cloud exec deploy/engram-cloud-postgres -- \
  sh -ec 'dropdb -U "$POSTGRES_USER" --force --if-exists "$POSTGRES_DB" && \
          createdb -U "$POSTGRES_USER" "$POSTGRES_DB"'
kubectl -n engram-cloud exec -i deploy/engram-cloud-postgres -- \
  sh -ec 'PGPASSWORD="$POSTGRES_PASSWORD" pg_restore -U "$POSTGRES_USER" \
          -d "$POSTGRES_DB" --no-owner --clean --if-exists' \
  < /tmp/engram_cloud-cutover.dump
kubectl -n engram-cloud scale deployment/engram-cloud --replicas=1
kubectl -n engram-cloud rollout status deployment/engram-cloud --timeout=5m

# 4. Apuntar Tailscale Serve :8443 al NodePort (el mapeo de :443 no se toca).
tailscale serve --bg --https=8443 http://127.0.0.1:31080
tailscale serve status

# 5. Verificar desde el fono/tailnet y read/write de memoria.
curl -fsS https://gabo-vm-arm.tail1a6b27.ts.net:8443/health
# ... probar mem_save/mem_search o engram sync --cloud --project gabo_harness

# 6. Recién entonces bajar el compose (conservar el volumen como respaldo).
docker compose -f ~/engram-cloud/docker-compose.yml down
```

Rollback mientras el compose siga disponible: `tailscale serve --bg --https=8443
http://127.0.0.1:18080`, `docker compose start cloud`; las escrituras hechas en
K3S durante la ventana se pierden si no se re-dumpean primero.

Con K3S como única fuente de verdad, el workflow de deploy revierte
automáticamente los Deployment cuyo template cambió en el run: Postgres primero
si falló su rollout, y Engram Cloud después, esperando el rollout de cada
rollback. Si el rollback automático no aplica (primer deploy) o falla, revisá
`kubectl -n engram-cloud rollout history deployment/engram-cloud-postgres` y
`deployment/engram-cloud`, revertí con `kubectl rollout undo` y, si la base
quedó inaccesible, restaurá el último dump del PVC de backups (ver Backups).

## Backups

- `CronJob engram-cloud-backup` (diario 02:00 UTC) ejecuta `pg_dump -Fc` a
  `/backups/engram_cloud-<timestamp>.dump` en el PVC `engram-cloud-backups`
  (local-path, 1Gi) y borra dumps con más de ~14 días (`-mtime +13`).
- Ambos PVCs viven en el mismo disco local del nodo (`local-path`); para
  recuperación ante pérdida de la VM se necesita copiar los dumps fuera del
  nodo (pendiente, igual que en el compose actual).
- Restore: escalar `engram-cloud` a 0, montar el PVC de backups en un pod
  utilitario con `postgres:16-alpine` (mismo digest) y ejecutar
  `pg_restore -h engram-cloud-postgres -U engram -d engram_cloud --no-owner
  --clean --if-exists /backups/<dump>.dump`, luego escalar a 1.

## Validación local

```bash
kubectl kustomize Engram_Cloud > /tmp/engram-cloud.yaml
bash Engram_Cloud/tests/validate-manifests.sh /tmp/engram-cloud.yaml
```

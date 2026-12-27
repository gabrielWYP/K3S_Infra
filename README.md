# K3S Infrastructure

Infraestructura como código (IaC) para desplegar un conjunto de aplicaciones en un clúster K3S sobre OCI, con Traefik como reverse proxy.

---

## 📁 Estructura del Repositorio

```
.
├── Asistente_Proveedor/             # Asistente de proveedores (API + Web + job de bootstrap)
├── Bot_Trading/                     # Monitor de posiciones Hyperliquid + collector de histórico
├── Business_Bot/                    # Bot de WhatsApp: 7 microservicios (base + overlays)
├── Engram_Cloud/                    # Engram Cloud + PostgreSQL 16 (acceso solo por tailnet)
├── Fulbito/                         # Copa Escolar de Fulbito + runner self-hosted in-cluster
├── Movistar/                        # Reto Movistar (front SPA + back FastAPI, dos pods)
├── Portfolio/                       # Sitio estático gabrielysidro.me
├── Sentiment_Analysis/              # Análisis de sentimiento (backend + modelo)
├── Vocational_Test/                 # Vocational Test App (la aplicación original del repo)
├── traefik/                         # Traefik v2.10 (reverse proxy, NodePorts 30080/30443)
├── monitoring/                      # Prometheus (ServiceMonitors), Loki y Promtail
├── helm/                            # Values de Prometheus
├── terraform/                       # IaC de OCI: un módulo raíz por compartimento
└── .github/workflows/               # 24 workflows (validate-*, deploy-*, bb-deploy-*)
```

Cada aplicación sigue la misma convención de carpetas numeradas:
`00-storage`, `01-rbac`, `02-config`, `03-workloads`, `04-networking`,
`05-operations` y un `kustomization.yaml` (los manifests se aplican con
kustomize: `kubectl apply -k <Aplicación>/`).

---

## 🔧 Setup Inicial

### 1. **Preparar K3S en la VM**

```bash
# Instalar K3S
curl -sfL https://get.k3s.io | K3S_KUBECONFIG_MODE="644" sh -

# Extraer kubeconfig
cat /etc/rancher/k3s/k3s.yaml > ~/k3s.yaml

# Editar: Cambiar 127.0.0.1 por la IP de la VM
sed -i 's/127.0.0.1/YOUR_VM_IP/g' ~/k3s.yaml

# Codificar en base64 (para GitHub Secrets)
cat ~/k3s.yaml | base64 -w 0 > /tmp/kubeconfig.b64
echo "Copia todo el contenido de /tmp/kubeconfig.b64 a GitHub Secrets como KUBECONFIG_B64"
```

### 2. **Agregar GitHub Secrets**

En el repositorio, ir a **Settings → Secrets and variables → Actions**

```
KUBECONFIG_B64              # ← De paso 1 (base64 del k3s.yaml)
# Secrets por aplicación (reconciliados por cada workflow de deploy):
ORACLE_USER, ORACLE_PASSWORD, ORACLE_CONNECTION_STRING, GROQ_API_KEY,
OCI_PREAUTH_URL_READ, SECRET_KEY            # Vocational_Test
ENGRAM_POSTGRES_PASSWORD, ENGRAM_CLOUD_TOKEN, ENGRAM_CLOUD_ADMIN,
ENGRAM_JWT_SECRET                           # Engram_Cloud
OPENCODE_KEY                                # Movistar (opcional durante la migración)
GHCR_PULL_TOKEN, GROQ_API_KEY, ...          # Business_Bot (por microservicio)
```

### 3. **Deploy**

Los deploys de cada aplicación son workflows **reutilizables** (`workflow_call`)
que dispara el repo de la app, y corren en runners **self-hosted** del clúster.
`deploy-engram-cloud.yml` además acepta `workflow_dispatch`:

```bash
gh workflow run deploy-engram-cloud.yml -R gabrielWYP/K3S_Infra
```

Deploy manual local (kustomize):

```bash
export KUBECONFIG=~/k3s.yaml

# Traefik
kubectl apply -k traefik/

# Una aplicación (ejemplo: Vocational Test)
kubectl apply -k Vocational_Test/
```

---

## 🌐 Arquitectura de Red

```
┌─────────────────────────────────────────────────────────────────┐
│ Internet                                                         │
│ <app>.gabrielysidro.me / <app>.ikigais.app (HTTPS)               │
│ Load Balancer público OCI                                        │
└──────────────────────────────┬──────────────────────────────────┘
                               │ Reenvía a la VM en el puerto 30080
                               ▼
            ┌──────────────────────────────────────┐
            │ VM OCI (sin IP pública)              │
            │ K3S Cluster                          │
            │ ┌──────────────────────────────────┐ │
            │ │ Traefik v2.10 (Service NodePort) │ │
            │ │ - web      :30080                │ │
            │ │ - websecure:30443                │ │
            │ │ - dashboard:8080 (solo interno)  │ │
            │ └──────────────────┬───────────────┘ │
            │       IngressRoutes por Host         │
            │    ┌───────────┬───────────┬──────┐  │
            │    ▼           ▼           ▼      ▼  │
            │ [App 1]    [App 2]    [App 3]  ...   │
            └──────────────────────────────────────┘
```

**Excepción — Engram Cloud (solo tailnet):** su Service es `NodePort 31080`
y **no tiene IngressRoute público**. El acceso entra por
`tailscale serve --https=8443 http://127.0.0.1:31080`
(`https://gabo-vm-arm.tail1a6b27.ts.net:8443`). No agregar un IngressRoute
para este servicio sin revisión de seguridad explícita: guarda memoria
personal y credenciales de proyecto.

---

## 🚀 Aplicaciones

| Aplicación | Host | Notas |
| --- | --- | --- |
| Vocational_Test | `vocational-test.gabrielysidro.me` / `vocational-test.ikigais.app` | App original. 1 replica, imagen `ghcr.io/gabrielwyp/gestpro-vocationaltest:main-0f2f063`, puerto 8000, health `/health`. También rutea `/vocational` en el apex y `ikigais.app`/`www`. |
| Asistente_Proveedor | `asistente-proveedor.{gabrielysidro.me,ikigais.app}` | Deployments API y Web con tag inmutable `main-<sha>` + job de bootstrap del owner. |
| Bot_Trading | `bot-trading.{gabrielysidro.me,ikigais.app}` | Monitor de posiciones Hyperliquid + CronJob collector de histórico (`17 */12 * * *`, sweep profundo con lookbacks por intervalo). Alertas de Telegram opcionales vía `secretRef`. ServiceMonitor expone `/metrics` y `/ready`; Promtail envía sus logs. |
| Business_Bot | `business-bot.{gabrielysidro.me,ikigais.app}` | 7 microservicios con kustomize (base + overlays): `router`, `tool-executor`, `response-generator`, `queue-consumer`, `whatsapp-gateway`, `audio-processor`, `image-processor`. |
| Engram_Cloud | *sin host público* (tailnet) | Engram Cloud 3.9.0 + PostgreSQL 16. NodePort 31080 vía Tailscale Serve `:8443`. Backup diario 02:00 UTC con retención ~14 días. Ver `Engram_Cloud/README.md`. |
| Fulbito | `fulbito.{gabrielysidro.me,ikigais.app}` | Copa Escolar de Fulbito. Incluye un runner de GitHub **self-hosted dentro del clúster** (namespace `fulbito`) para su deploy. |
| Movistar | `reto-movistar.{gabrielysidro.me,ikigais.app}` | Dos pods: front SPA (Nginx) + back FastAPI (3 agentes). Storage SON-IA durable con job de preflight, middleware de auth para analistas y auditoría de runs en Object Storage de OCI. Ver `Movistar/README.md`. |
| Portfolio | `gabrielysidro.me` / `www.gabrielysidro.me` | Sitio estático en el dominio raíz (cutover desde Vocational Test) + middleware de security headers. |
| Sentiment_Analysis | `sentiment-analysis.{gabrielysidro.me,ikigais.app}` | Backend + deployment del modelo. |

---

## 🏗️ Terraform (OCI)

`terraform/` mapea la tenancy de OCI (`us-ashburn-1`) con **un módulo raíz
aislado por compartimento** e `import {}` blocks nativos:
`root`, `prd`, `dev`, `demo1`, `lab3-cloud` y `oci-aa-demos`.
Estado remoto en Object Storage (`bucketDemosWEB`), guardas
`prevent_destroy` sobre recursos críticos e inventario de recursos
ociosos en `terraform/AUDIT_UNUSED_RESOURCES.md`. Ver `terraform/README.md`.

---

## 🔄 Workflows de CI/CD

### Validación (en PRs sobre el directorio de cada app + manual)

| Workflow | Dispara | Qué hace |
| --- | --- | --- |
| `validate-asistente-proveedor.yml` | PR en `Asistente_Proveedor/**` | render kustomize + guardas + kubeconform + yamllint |
| `validate-bot-trading.yml` | PR en `Bot_Trading/**` | idem + verificación de secrets permitidos |
| `validate-engram-cloud.yml` | PR en `Engram_Cloud/**` | idem (`Engram_Cloud/tests/validate-manifests.sh`) |
| `validate-fulbito.yml` | PR en `Fulbito/**` | idem (`Fulbito/tests/validate-manifests.sh`) |
| `validate-movistar.yml` | PR en `Movistar/**` | idem + tests de auth/storage/secrets |
| `validate-portfolio.yml` | PR en `Portfolio/**` o `Vocational_Test/04-networking/ingressroute.yaml` | idem |
| `validate-terraform.yml` | PR en `terraform/**` | `terraform fmt -check -recursive` + `init -backend=false` + `validate` por compartimento |
| `validate-manifests.yml` | Reutilizable (`workflow_call`) | kubeconform + yamllint sobre un path dado; lo usan los `bb-deploy-*` |

### Deploy (reutilizables, llamados desde el repo de cada app, runners self-hosted)

| Workflow | Notas |
| --- | --- |
| `deploy-vocational-test.yml` | Reconciliar secret + rollout + health check + rollback |
| `deploy-asistente-proveedor.yml` | API y Web con el mismo tag inmutable |
| `deploy-bot-trading.yml` | Monitor + collector + secret opcional de Telegram |
| `deploy-engram-cloud.yml` | Namespace + reconciliar `engram-cloud-secrets` + rollouts + `tailscale serve` aviso. También `workflow_dispatch`. |
| `deploy-fulbito.yml` | Corre en el runner in-cluster (`[self-hosted, fulbito]`); health probe portable (curl 7.68) |
| `deploy-movistar.yml` | Conserva topología legacy hasta smoke tests; secret `OPENCODE_KEY` opcional con fallback |
| `deploy-portfolio.yml` | Cutover del ingress del apex a `portfolio` |
| `deploy-sentiment-analysis.yml` | Backend + modelo |
| `deploy-traefik.yml` | Único que dispara por push: cambios en `traefik/**`. También manual. |
| `bb-deploy-*.yml` (×7) | Uno por microservicio de Business_Bot; reusan `validate-manifests.yml` |

---

## 📊 Comandos Útiles

```bash
export KUBECONFIG=~/k3s.yaml

# Namespaces
kubectl get ns

# Ejemplo con Vocational Test
kubectl get pods -n vocational-test
kubectl logs -f deployment/vocational-test -n vocational-test
kubectl get svc -n vocational-test            # service: vocational-test-service

# IngressRoutes
kubectl get ingressroute -A

# Aplicar / actualizar una app (kustomize)
kubectl apply -k Vocational_Test/

# Actualizar imagen
kubectl set image deployment/vocational-test \
  vocational-test-app=ghcr.io/gabrielwyp/gestpro-vocationaltest:new-tag \
  -n vocational-test
kubectl rollout status deployment/vocational-test -n vocational-test
kubectl rollout undo deployment/vocational-test -n vocational-test

# Health check
kubectl port-forward -n vocational-test svc/vocational-test-service 8000:8000
curl http://localhost:8000/health
```

---

## 🔐 Gestión de Secrets

- Los **ConfigMaps** solo guardan valores no sensibles.
- Los **workflows de deploy reconcilian los Secrets** a partir de los
  secretos de GitHub (`vocational-test-secrets`, `engram-cloud-secrets`,
  `reto-movistar-opencode`, etc.). No se comitea ningún valor secreto:
  `.gitignore` excluye kubeconfigs, `*.tfstate*`, `*.tfvars`, `.env`,
  `secrets*.yaml` y claves `.pem`/`.key`.

```bash
# Crear/actualizar a mano (ejemplo)
kubectl create secret generic vocational-test-secrets \
  --from-literal=ORACLE_USER="user" \
  ... \
  -n vocational-test \
  --dry-run=client -o yaml | kubectl apply -f -

# Ver (nombres, no valores)
kubectl get secrets -n vocational-test

# Forzar rollout para que tome un secret nuevo
kubectl rollout restart deployment/vocational-test -n vocational-test
```

---

## 🔍 Troubleshooting

```bash
# Pod no inicia
kubectl describe pod <POD_NAME> -n <namespace>
kubectl logs <POD_NAME> -n <namespace>
kubectl logs --previous <POD_NAME> -n <namespace>   # Si crasheó

# Traefik no rutea tráfico
kubectl logs -f deployment/traefik -n traefik
kubectl describe ingressroute <app> -n <namespace>
kubectl get svc -n <namespace>

# Test conectividad desde un pod de Traefik
kubectl exec -it <TRAEFIK_POD> -n traefik -- \
  curl http://<service>.<namespace>.svc.cluster.local:8000/health

# Reporte / eventos
kubectl get events -A --sort-by='.lastTimestamp' | tail -20
kubectl cluster-info dump --output-directory=/tmp/k3s-debug
```

---

## 📈 Agregar una Aplicación Nueva

1. **Crear directorio** `<App>/` con la convención numerada y su
   `kustomization.yaml`.
2. **IngressRoute** en `<App>/04-networking/ingressroute.yaml` con ambos dominios:
   ```yaml
   - match: Host(`new-app.gabrielysidro.me`) || Host(`new-app.ikigais.app`)
     kind: Rule
     services:
     - name: new-app-service
       port: 8080
   ```
3. **Workflows** `validate-<app>.yml` (PRs) y `deploy-<app>.yml`
   (reutilizable, self-hosted), siguiendo el patrón de una app existente.
4. El repo de la app dispara el deploy con `workflow_call`; sin downtime ✨
   (salvo Engram Cloud, que a propósito no tiene exposición pública).

---

## 📞 Contacto & Notas

- **Repo**: `https://github.com/gabrielwyp/K3S-Infra`
- **Cluster**: K3S en una VM de OCI (sin IP pública), detrás del Load Balancer público de OCI
- **Dominios**: `gabrielysidro.me` y `ikigais.app` (ambos apuntan al LB)
- **Monitoring**: Prometheus (values en `helm/prometheus`), Loki y Promtail en `monitoring/`

---

**Last Updated**: 26 Diciembre 2026  
**Maintainer**: Gabriel WP  
**Status**: ✅ Multi-aplicación en producción

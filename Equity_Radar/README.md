# Equity Radar · S&P 500 (SEC EDGAR)

Radar fundamental y motor de backtesting *point-in-time* para las ~500 empresas del **S&P 500**, alimentado directamente desde la API oficial de **SEC EDGAR** (`10-K`/`10-Q` XBRL) y cotizaciones de mercado.

- **Namespace:** `equity-radar`
- **Hosts públicos:** `equity-radar.gabrielysidro.me` · `equity-radar.ikigais.app`
- **Imagen:** `ghcr.io/gabrielwyp/equity-radar` (`linux/arm64`)

## Flujo CI/CD

1. **Pull Requests** → `.github/workflows/validate-equity-radar.yml`: `pytest`, build Docker, `kubectl kustomize` (app + `ci-runner`), `validate-manifests.sh`, `kubeconform -strict` y `yamllint`.
2. **Push a `main`** → `.github/workflows/deploy-equity-radar.yml`:
   - Valida manifiestos y construye/publica `ghcr.io/gabrielwyp/equity-radar:main-<sha12>` (`linux/arm64`) en `ubuntu-latest`.
   - Despliega en el runner **dentro del cluster** (`Equity_Radar/ci-runner`, labels `[self-hosted, equity-radar]`) con un `ServiceAccount` limitado exclusivamente al namespace `equity-radar` (sin kubeconfig como secret).
   - Verifica `/health`, `/ready` (interno `200`, Traefik `403`) y que `POST /api/refresh` sin token devuelva `401/403`.

## Bootstrap (una sola vez, manual)

```bash
kubectl apply -f Equity_Radar/ci-runner/namespace.yaml

# 1. Token de registro del runner (válido 1h; la registración queda persistida en el PVC)
kubectl -n equity-radar create secret generic equity-radar-runner-registration \
  --from-literal=RUNNER_TOKEN="$(gh api -X POST repos/gabrielWYP/K3S_Infra/actions/runners/registration-token --jq .token)"

# 2. Token de administrador para el botón 🔒 Admin (POST /api/refresh y /api/backtest/run)
kubectl -n equity-radar create secret generic equity-radar-admin \
  --from-literal=EQUITY_RADAR_ADMIN_TOKEN="$(openssl rand -base64 24)"

# 3. Levantar el runner in-cluster
kubectl apply -k Equity_Radar/ci-runner
```

Para consultar tu token de administrador en cualquier momento:
```bash
kubectl -n equity-radar get secret equity-radar-admin \
  -o jsonpath='{.data.EQUITY_RADAR_ADMIN_TOKEN}' | base64 -d; echo
```

## Cloudflare DNS

Crear registro DNS **Proxied**:
- `Type: CNAME`, `Name: equity-radar`, `Target: gabrielysidro.me` (en la zona `gabrielysidro.me`)
- Opcional: `Type: CNAME`, `Name: equity-radar`, `Target: ikigais.app` (en la zona `ikigais.app`)

## Orden de ejecución y cadencia

1. **`equity-radar-refresh` (CronJob, Lun–Vie 22:15 UTC):** actualiza cotizaciones post-cierre, detecta nuevos `10-Q`/`10-K` en SEC EDGAR y recalcula scores `v3` en SQLite (`WAL`).
2. **`equity-radar` (Deployment :8080):** sirve el dashboard web; las vistas son públicas (solo lectura) y los botones de disparo manual requieren el token de administrador (`🔒 Admin`).
3. **`equity-radar-backtest` (CronJob trimestral, 1er domingo Ene/Abr/Jul/Oct 06:00 UTC):** re-valida el backtest histórico sobre el S&P 500.

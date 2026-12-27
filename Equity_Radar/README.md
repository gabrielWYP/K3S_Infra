# Equity Radar · S&P 500 (SEC EDGAR)

Radar fundamental y motor de backtesting *point-in-time* para las ~500 empresas del **S&P 500**, alimentado directamente desde la API oficial de **SEC EDGAR** (`10-K`/`10-Q` XBRL) y cotizaciones de mercado.

## Orden de ejecución y cadencia recomendada

1. **Refresco diario post-cierre (`equity-radar-refresh`, Lun–Vie 22:15 UTC):**
   - Descarga precios de cierre del día, revisa si alguna empresa del S&P 500 publicó un nuevo `10-Q` o `10-K` en SEC EDGAR (las empresas tienen cierres fiscales escalonados durante todo el año), recalcula múltiplos (`P/S`, `PEG`, `P/E`, `P/FCF`, DCF) y actualiza el SQLite en modo WAL.
2. **Validación histórica trimestral (`equity-radar-backtest`, 1er domingo de Ene/Abr/Jul/Oct 06:00 UTC):**
   - Re-ejecuta el backtest *point-in-time* sobre el S&P 500 para monitorear la estabilidad de los factores (Spearman IC y spreads) sin sobreajustar pesos semanalmente.
3. **Dashboard Web (`equity-radar` Deployment en puerto `8080`):**
   - Sirve el ranking **Top 10 Comprar / Top 10 No Comprar** por horizontes (`Global`, `1–2 años`, `5–10+ años`), fichas detalladas con gráficas SEC y la pestaña **Backtesting (2019–2026 y 2014–2018 Out-of-Time)**.

## Desarrollo local

```bash
cd Equity_Radar/app
pip install -r requirements.txt pytest
pytest -v

# Escanear Top 10 o S&P 500
python analyzer.py --universe top10
python server.py --port 8080
```

## Despliegue en K3S

- **Namespace:** `equity-radar`
- **Dominios:** `equity-radar.gabrielysidro.me` y `equity-radar.ikigais.app` (Traefik `IngressRoute` con `equity-radar-security-headers`)
- **Almacenamiento:** PVC `equity-radar-data` (`4Gi`, `local-path`) compartido entre el `Deployment` web y los `CronJob` en `gabo-vm-arm` (SQLite en modo `WAL`).
- **CI/CD:**
  - PRs → `.github/workflows/validate-equity-radar.yml` (`pytest`, build Docker, `kubectl kustomize`, `validate-manifests.sh`, `kubeconform -strict`, `yamllint`).
  - Push a `main` / `workflow_dispatch` → `.github/workflows/deploy-equity-radar.yml` (construye imagen `linux/arm64` en `ghcr.io/gabrielwyp/equity-radar` y despliega a K3S con verificación `/health` y `/ready`).

#!/usr/bin/env bash
# Structural guards for the rendered Engram Cloud manifests. Run with bash.
set -euo pipefail

manifest="${1:?usage: validate-manifests.sh <rendered-manifest.yaml>}"

fail() {
  echo "Engram Cloud manifest guard failed: $*" >&2
  exit 1
}

# Every namespaced object must land in the engram-cloud namespace.
grep --fixed-strings --quiet 'namespace: engram-cloud' "${manifest}" \
  || fail "missing engram-cloud namespace"
if grep '^  namespace:' "${manifest}" | grep -v 'namespace: engram-cloud$' > /dev/null; then
  fail "found an object outside the engram-cloud namespace"
fi

# Secret values are reconciled by the deploy workflow, never committed.
if grep --quiet '^kind: Secret$' "${manifest}"; then
  fail "Secret objects must not be part of the Kustomize render"
fi

# Tailnet-only: no public Traefik ingress/middleware for this service.
if grep --extended-regexp --quiet '^kind: (Ingress|IngressRoute|Middleware)$' "${manifest}"; then
  fail "public ingress resources are not allowed (Engram Cloud is tailnet-only)"
fi
grep --fixed-strings --quiet 'nodePort: 31080' "${manifest}" \
  || fail "missing tailnet NodePort 31080"

test "$(grep --count '^kind: Deployment$' "${manifest}")" = "2" \
  || fail "expected exactly two Deployments (postgres and cloud)"
grep --fixed-strings --quiet 'kind: CronJob' "${manifest}" \
  || fail "missing Postgres backup CronJob"

grep --fixed-strings --quiet \
  'image: ghcr.io/gentleman-programming/engram@sha256:814834f06d0eee754f22594a48e3c4a3ca02a33bba6d0532e4905ba31e76a53a' \
  "${manifest}" || fail "Engram image digest is not pinned"
grep --fixed-strings --quiet \
  'image: postgres:16-alpine@sha256:e7642ac3e515e24afb33f63eb6a21f3326e4c0ae6110129f5ef206ee48502c93' \
  "${manifest}" || fail "Postgres image digest is not pinned"

grep --fixed-strings --quiet 'path: /health' "${manifest}" \
  || fail "missing /health HTTP probes"
grep --fixed-strings --quiet 'pg_isready' "${manifest}" \
  || fail "missing Postgres probes"
grep --fixed-strings --quiet 'readOnlyRootFilesystem: true' "${manifest}" \
  || fail "containers must drop root filesystem writes"
grep --fixed-strings --quiet 'type: Recreate' "${manifest}" \
  || fail "Postgres must use the Recreate strategy"
grep --fixed-strings --quiet 'claimName: engram-cloud-postgres' "${manifest}" \
  || fail "missing Postgres PVC claim"
grep --fixed-strings --quiet 'key: ENGRAM_DATABASE_URL' "${manifest}" \
  || fail "cloud must read ENGRAM_DATABASE_URL from the Secret"
grep --fixed-strings --quiet 'key: ENGRAM_CLOUD_TOKEN' "${manifest}" \
  || fail "cloud must read ENGRAM_CLOUD_TOKEN from the Secret"
grep --fixed-strings --quiet 'key: ENGRAM_JWT_SECRET' "${manifest}" \
  || fail "cloud must read ENGRAM_JWT_SECRET from the Secret"
grep --fixed-strings --quiet 'init-permissions' "${manifest}" \
  || fail "missing Postgres data directory ownership init"
grep --fixed-strings --quiet 'wait-for-postgres' "${manifest}" \
  || fail "missing wait-for-postgres init"
grep --fixed-strings --quiet "ENGRAM_CLOUD_ALLOWED_PROJECTS: '*'" "${manifest}" \
  || fail "missing ENGRAM_CLOUD_ALLOWED_PROJECTS"
grep --fixed-strings --quiet 'engram_cloud-*.dump' "${manifest}" \
  || fail "missing Postgres backup dump"
grep --fixed-strings --quiet 'mtime +13' "${manifest}" \
  || fail "missing backup retention guard"

echo "Engram Cloud manifest guards passed"

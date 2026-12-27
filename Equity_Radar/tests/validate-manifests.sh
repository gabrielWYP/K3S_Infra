#!/usr/bin/env bash
# Structural guards for the rendered Equity Radar manifests.
set -euo pipefail

manifest="${1:?usage: validate-manifests.sh <rendered-manifest.yaml>}"

fail() {
  echo "Equity Radar manifest guard failed: $*" >&2
  exit 1
}

# Every namespaced resource must land in the equity-radar namespace.
grep --fixed-strings --quiet 'namespace: equity-radar' "${manifest}" \
  || fail "missing equity-radar namespace"
if grep '^  namespace:' "${manifest}" | grep -v 'namespace: equity-radar$' > /dev/null; then
  fail "found an object outside the equity-radar namespace"
fi

# Never commit Secret manifests.
if grep --quiet '^kind: Secret$' "${manifest}"; then
  fail "Secret objects must not be part of the Kustomize render"
fi

test "$(grep --count '^kind: Deployment$' "${manifest}")" = "1" \
  || fail "expected exactly one Deployment"
test "$(grep --count '^kind: Service$' "${manifest}")" = "1" \
  || fail "expected exactly one Service"
test "$(grep --count '^kind: IngressRoute$' "${manifest}")" = "1" \
  || fail "expected exactly one IngressRoute"
test "$(grep --count '^kind: CronJob$' "${manifest}")" = "2" \
  || fail "expected exactly two CronJobs (refresh and backtest)"

grep --fixed-strings --quiet 'ghcr.io/gabrielwyp/equity-radar:bootstrap' "${manifest}" \
  || fail "missing bootstrap image tag placeholder"
grep --fixed-strings --quiet 'path: /health' "${manifest}" \
  || fail "missing /health HTTP probe"
grep --fixed-strings --quiet 'path: /ready' "${manifest}" \
  || fail "missing /ready HTTP probe"
grep --fixed-strings --quiet 'readOnlyRootFilesystem: true' "${manifest}" \
  || fail "containers must drop root filesystem writes"
grep --fixed-strings --quiet 'runAsNonRoot: true' "${manifest}" \
  || fail "pods must run as non-root"
grep --fixed-strings --quiet 'claimName: equity-radar-data' "${manifest}" \
  || fail "missing equity-radar-data PVC claim"
grep --fixed-strings --quiet 'equity-radar.gabrielysidro.me' "${manifest}" \
  || fail "missing gabrielysidro.me host route"
grep --fixed-strings --quiet 'equity-radar.ikigais.app' "${manifest}" \
  || fail "missing ikigais.app host route"

echo "Equity Radar manifest guards passed"

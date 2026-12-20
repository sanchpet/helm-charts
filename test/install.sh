#!/usr/bin/env bash
# Install the Miniflux chart on a throwaway kind cluster and sign in through the API.
set -euo pipefail
cd "$(dirname "$0")/.."
cluster=helm-charts-test
dir=$(mktemp -d); export KUBECONFIG=$dir/kubeconfig
cleanup() { status=$?; [ "$status" = 0 ] || kubectl get pods,events -A || true; kind delete cluster --name $cluster -q; rm -rf "$dir"; exit "$status"; }
trap cleanup EXIT  # subshells do not inherit it
kind create cluster --name $cluster --wait 2m -q
# Saves a download where the images are already in Docker; the node pulls what is missing.
for image in postgres:17-alpine "$(helm template charts/miniflux --values charts/miniflux/ci/default-values.yaml --show-only templates/deployment.yaml | awk '$1 == "image:" {print $2}')"; do
  docker image inspect "$image" >/dev/null 2>&1 && kind load docker-image "$image" --name $cluster -q || true
done

helm install cnpg cloudnative-pg --repo https://cloudnative-pg.github.io/charts --version 0.29.2 \
  -n cnpg-system --create-namespace --wait --timeout 5m >/dev/null

check() { # values file, admin, password, base path
  local ns; ns=test-$(basename "$1" -values.yaml)
  echo "== $ns"
  kubectl create namespace "$ns" >/dev/null
  kubectl -n "$ns" apply -f test/postgres.yaml >/dev/null
  kubectl -n "$ns" rollout status deployment/postgres --timeout 3m >/dev/null
  helm install reader charts/miniflux -n "$ns" --values "$1" --wait --timeout 5m >/dev/null
  helm test reader -n "$ns" >/dev/null || { kubectl -n "$ns" logs --prefix -l job-name=reader-miniflux-test; return 1; }
  # From inside the cluster, through the Service: no port-forward to race with.
  kubectl -n "$ns" exec deployment/postgres -- \
    wget -qO- --header "Authorization: Basic $(printf '%s:%s' "$2" "$3" | base64)" \
    "http://reader-miniflux:$(kubectl -n "$ns" get svc reader-miniflux -o jsonpath='{.spec.ports[0].port}')$4/v1/me" \
    | grep -F "\"username\":\"$2\"" | grep -F '"is_admin":true' >/dev/null
  echo "installed, tested, signed in as $2"
}
# Separate namespaces, so at the same time. A plain `wait` would lose the exit codes.
check charts/miniflux/ci/default-values.yaml admin test-password "" & first=$!
check charts/miniflux/ci/subpath-values.yaml owner test-password /feeds & second=$!
check charts/miniflux/ci/cnpg-values.yaml admin test-password "" & third=$!
failed=0; wait $first || failed=1; wait $second || failed=1; wait $third || failed=1
exit $failed

#!/usr/bin/env bash
# Lint every chart with each of its ci/ values and validate the rendered objects.
set -euo pipefail
cd "$(dirname "$0")/.."
catalog='https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
for chart in charts/*/; do
  for values in "$chart"ci/*-values.yaml; do
    echo "== $values"
    helm lint --strict --quiet "$chart" --values "$values"
    helm template test "$chart" --values "$values" \
      | kubeconform -strict -summary -schema-location default -schema-location "$catalog" -
  done
done
actionlint

before=$(cat charts/*/README.md | git hash-object --stdin)
helm-docs --chart-search-root charts --log-level error
[ "$before" = "$(cat charts/*/README.md | git hash-object --stdin)" ] || { echo "README was stale, regenerated: commit it" >&2; exit 1; }

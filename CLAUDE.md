# helm-charts: instructions for Claude Code

Helm charts in `charts/<name>/`, released separately by release-please and pushed to `oci://ghcr.io/sanchpet/charts`. Commands are in `README.md`, the release process in `CONTRIBUTING.md`.

## Decisions in charts/miniflux

- No PostgreSQL of its own: a connection URL from a Secret, or a CloudNativePG `Cluster` whose spec is passed through as it is. The cluster is kept on uninstall.
- `config` is a plain map of Miniflux's own variable names, so a new setting needs no chart change. The template refuses secrets there and the variables the chart sets itself.
- Liveness is `/healthz` and readiness `/readyz`. `/healthcheck` pings the database, so it must not be the liveness probe.
- The selector labels are immutable in Kubernetes: changing them breaks every upgrade.

## Conventions

- English for all repository artifacts. Branch and pull request, small commits with `--signoff`.
- No real instance addresses or credentials: examples use `example.org`.

# helm-charts

Helm charts by [sanchpet](https://github.com/sanchpet), published as OCI artifacts to `oci://ghcr.io/sanchpet/charts`.

| Chart | What it installs |
|---|---|
| [miniflux](charts/miniflux) | [Miniflux](https://miniflux.app), a minimalist feed reader |

## Develop

```sh
mise install
mise run ci             # lint, rendered objects against their schemas, template tests
mise run install-test   # install on a throwaway kind cluster (needs Docker)
mise run docs           # after a change in values.yaml
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

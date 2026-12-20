# miniflux

A Helm chart for [Miniflux](https://miniflux.app), a minimalist feed reader, running the upstream image. It is not an official chart.

It needs PostgreSQL: any existing one, or a [CloudNativePG](https://cloudnative-pg.io) cluster the chart creates when that operator is installed.

## Install

```sh
kubectl create secret generic miniflux-admin --from-literal=password=<initial password>
helm install miniflux oci://ghcr.io/sanchpet/charts/miniflux --values values.yaml
```

```yaml
config:
  BASE_URL: https://reader.example.org/
cnpg:
  enabled: true
admin:
  existingSecret:
    name: miniflux-admin
httpRoutes:
  main:
    parentRefs:
      - {name: public, namespace: gateway, sectionName: https}
    hostnames: [reader.example.org]
```

For another PostgreSQL leave `cnpg` out and name a Secret with the connection URL:

```yaml
database:
  existingSecret:
    name: miniflux-database
    key: uri
```

Check it with `helm test miniflux`.

## Good to know

- Any [Miniflux setting](https://miniflux.app/docs/configuration.html) goes into `config` under its own name. Secret ones are refused there: pass them with `extraEnv` or `envFrom`.
- Miniflux exits when it cannot reach the database on start, so on the first install with `cnpg.enabled` it restarts a few times until the cluster is up.
- The CloudNativePG cluster and its data outlive `helm uninstall`: delete the `Cluster` yourself. It has one instance and no backups until `cnpg.spec` says otherwise.
- A new Miniflux version migrates the database on start, and there is no way back without a backup.
- The administrator is created only if absent. Changing the password in the Secret later does nothing.
- When the database is down the pod becomes unready but is not restarted.
- Changing a Secret that the chart did not create does not restart the pod.

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| admin.create | bool | `true` | Create an administrator on start if the user does not exist. An existing one is not changed. |
| admin.existingSecret.key | string | `"password"` | Key of the password. |
| admin.existingSecret.name | string | `""` | Secret with the initial password. |
| admin.password | string | `""` | Initial password. The chart puts it in a Secret; prefer `existingSecret`. |
| admin.username | string | `"admin"` |  |
| affinity | object | `{}` |  |
| cnpg.annotations | object | `{"helm.sh/resource-policy":"keep"}` | By default Helm leaves the cluster and its data in place on uninstall or when this is disabled. |
| cnpg.enabled | bool | `false` | Create a [CloudNativePG](https://cloudnative-pg.io) cluster `<fullname>-db`. Its operator must be installed. Without another `database` the chart connects with the Secret the operator writes. |
| cnpg.spec | object | `{"bootstrap":{"initdb":{"database":"miniflux","owner":"miniflux"}},"instances":1,"storage":{"size":"2Gi"}}` | Any field of the [Cluster spec](https://cloudnative-pg.io/documentation/current/cloudnative-pg.v1/#clusterspec), merged over these. Pin `imageName` to choose the PostgreSQL version, and set up backups here. |
| config | object | `{}` | Miniflux [settings](https://miniflux.app/docs/configuration.html) that are not secret, by their environment variable name. `BASE_URL` is the address users open. |
| database.existingSecret.key | string | `"uri"` | Key of the URL. |
| database.existingSecret.name | string | `""` | Secret with the connection URL. For a CloudNativePG cluster `db` it is `db-app`. |
| database.url | string | `""` | Connection URL. Leave both ways empty with `cnpg.enabled`. The chart puts it in a Secret; prefer `existingSecret`. |
| deploymentAnnotations | object | `{}` |  |
| envFrom | list | `[]` | Secrets or ConfigMaps to read environment variables from. |
| extraEnv | list | `[]` | Extra environment variables, for example a secret setting: `{name: OAUTH2_CLIENT_SECRET, valueFrom: {secretKeyRef: {name: ..., key: ...}}}`. |
| extraVolumeMounts | list | `[]` |  |
| extraVolumes | list | `[]` | Extra volumes, for example a CA bundle. |
| fullnameOverride | string | `""` | Replaces the whole resource name. |
| httpRoutes | object | `{}` | Gateway API routes by name. `main` is named like the release, others get their key as a suffix. Each takes `parentRefs`, `hostnames`, `annotations` and `rules`; without `rules` it sends everything to Miniflux. |
| image.pullPolicy | string | `"IfNotPresent"` |  |
| image.repository | string | `"ghcr.io/miniflux/miniflux"` |  |
| image.tag | string | `""` | Defaults to `<appVersion>-distroless`. A digest can follow: `2.3.6-distroless@sha256:...`. |
| imagePullSecrets | list | `[]` | Names of pull secrets: `[{name: my-secret}]`. |
| ingress.annotations | object | `{}` |  |
| ingress.className | string | `""` |  |
| ingress.enabled | bool | `false` |  |
| ingress.hosts | list | `[]` | Host names. Each gets the path of `config.BASE_URL`, or `/`. |
| ingress.tls | list | `[]` |  |
| metrics.allowedNetworks | list | `[]` | Networks that may read the metrics, required when they are enabled. Miniflux checks the address that connects to it: if an ingress or gateway falls into these networks, the metrics are public. Then also set `METRICS_USERNAME` and `METRICS_PASSWORD`. |
| metrics.enabled | bool | `false` | Serve Prometheus metrics at `/metrics`, on the same port as the reader. |
| metrics.serviceMonitor.basicAuth | object | `{}` | Credentials as in the ServiceMonitor API, when `METRICS_USERNAME` is set. |
| metrics.serviceMonitor.enabled | bool | `false` | Create a ServiceMonitor (needs the Prometheus Operator CRDs). |
| metrics.serviceMonitor.interval | string | `"1m"` |  |
| metrics.serviceMonitor.labels | object | `{}` |  |
| nameOverride | string | `""` | Replaces the chart name in resource names. |
| nodeSelector | object | `{}` |  |
| podAnnotations | object | `{}` |  |
| podLabels | object | `{}` |  |
| podSecurityContext.runAsNonRoot | bool | `true` |  |
| podSecurityContext.seccompProfile.type | string | `"RuntimeDefault"` |  |
| priorityClassName | string | `""` |  |
| replicaCount | int | `1` | Every replica polls the feeds on its own, so a second one fetches them twice. |
| resources | object | `{}` | For example `{requests: {cpu: 10m, memory: 64Mi}, limits: {memory: 64Mi}}`. |
| securityContext.allowPrivilegeEscalation | bool | `false` |  |
| securityContext.capabilities.drop[0] | string | `"ALL"` |  |
| securityContext.readOnlyRootFilesystem | bool | `true` |  |
| service.annotations | object | `{}` |  |
| service.port | int | `80` |  |
| service.type | string | `"ClusterIP"` |  |
| serviceAccountName | string | `""` | Service account of the pod. Miniflux does not use the Kubernetes API, so none is created and no token is mounted. |
| startupFailureThreshold | int | `60` | How long migrations may take on start before the container is restarted: 10 s each. |
| strategy | object | `{"type":"RollingUpdate"}` | Deployment strategy. |
| tolerations | list | `[]` |  |
| topologySpreadConstraints | list | `[]` |  |

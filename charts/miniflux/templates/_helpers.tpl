{{- define "miniflux.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "miniflux.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := include "miniflux.name" . }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "miniflux.selectorLabels" -}}
app.kubernetes.io/name: {{ include "miniflux.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "miniflux.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{ include "miniflux.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "miniflux.image" -}}
{{- printf "%s:%s" .Values.image.repository (default (printf "%s-distroless" .Chart.AppVersion) .Values.image.tag) }}
{{- end }}

{{/* Secret and key with the connection URL: given, created by this chart, or written by CloudNativePG. */}}
{{- define "miniflux.databaseSecret" -}}
{{- if .Values.database.existingSecret.name }}
name: {{ .Values.database.existingSecret.name }}
key: {{ .Values.database.existingSecret.key }}
{{- else if .Values.database.url }}
name: {{ include "miniflux.fullname" . }}
key: database-url
{{- else }}
name: {{ include "miniflux.fullname" . }}-db-app
key: uri
{{- end }}
{{- end }}

{{/* Path of BASE_URL without the trailing slash, empty at the root. */}}
{{- define "miniflux.basePath" -}}
{{- with .Values.config.BASE_URL }}{{ (urlParse .).path | trimSuffix "/" }}{{ end }}
{{- end }}

{{/* Helm reads numbers as float64, and 1000000 would print as 1e+06. */}}
{{- define "miniflux.envValue" -}}
{{- if kindIs "float64" . }}{{ int64 . | toString | quote }}{{ else }}{{ toString . | quote }}{{ end }}
{{- end }}

{{- define "miniflux.validate" -}}
{{- range $name := list "DATABASE_URL" "ADMIN_PASSWORD" "OAUTH2_CLIENT_SECRET" "METRICS_PASSWORD" "MEDIA_PROXY_PRIVATE_KEY" "YOUTUBE_API_KEY" }}
{{- if hasKey $.Values.config $name }}
{{- fail (printf "config.%s is a secret and would be readable in the Deployment: use database, admin, extraEnv or envFrom" $name) }}
{{- end }}
{{- end }}
{{- range $name := list "LISTEN_ADDR" "PORT" "RUN_MIGRATIONS" "CREATE_ADMIN" "ADMIN_USERNAME" "METRICS_COLLECTOR" "METRICS_ALLOWED_NETWORKS" }}
{{- if hasKey $.Values.config $name }}
{{- fail (printf "config.%s is set by the chart: use the admin and metrics values" $name) }}
{{- end }}
{{- end }}
{{- if and .Values.database.url .Values.database.existingSecret.name }}
{{- fail "set either database.url or database.existingSecret.name, not both" }}
{{- end }}
{{- if not (or .Values.database.url .Values.database.existingSecret.name .Values.cnpg.enabled) }}
{{- fail "Miniflux needs PostgreSQL: set database.existingSecret.name, database.url or cnpg.enabled" }}
{{- end }}
{{- if and .Values.cnpg.enabled (not .Values.database.existingSecret.name) (dig "bootstrap" "initdb" "secret" "name" "" .Values.cnpg.spec) }}
{{- fail "with cnpg.spec.bootstrap.initdb.secret the operator writes no connection URL: set database.existingSecret.name" }}
{{- end }}
{{- if .Values.admin.create }}
{{- if and .Values.admin.password .Values.admin.existingSecret.name }}
{{- fail "set either admin.password or admin.existingSecret.name, not both" }}
{{- end }}
{{- if not (or .Values.admin.password .Values.admin.existingSecret.name) }}
{{- fail "set admin.existingSecret.name or admin.password, or admin.create=false" }}
{{- end }}
{{- end }}
{{- if and .Values.metrics.enabled (not .Values.metrics.allowedNetworks) }}
{{- fail "metrics.enabled needs metrics.allowedNetworks" }}
{{- end }}
{{- if and .Values.metrics.serviceMonitor.enabled (not .Values.metrics.enabled) }}
{{- fail "metrics.serviceMonitor.enabled needs metrics.enabled" }}
{{- end }}
{{- end }}

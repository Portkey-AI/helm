{{/*
Create the image pull credentials
Supports both username/password and direct auth token
*/}}
{{- define "imagePullSecret" }}
{{- with . }}
{{- if .auth }}
{{- printf "{\"auths\":{\"%s\":{\"auth\":\"%s\"}}}" .registry .auth | b64enc }}
{{- else }}
{{- printf "{\"auths\":{\"%s\":{\"username\":\"%s\",\"password\":\"%s\",\"email\":\"%s\",\"auth\":\"%s\"}}}" .registry .username .password .email (printf "%s:%s" .username .password | b64enc) | b64enc }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Expand the name of the chart.
*/}}
{{- define "portkey.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "portkey.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "portkey.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "portkey.labels" -}}
{{- if .Values.commonLabels }}
{{ toYaml .Values.commonLabels }}
{{- end }}
helm.sh/chart: {{ include "portkey.chart" . }}
{{ include "portkey.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Common annotations
*/}}
{{- define "portkey.annotations" -}}
{{- if .Values.commonAnnotations }}
{{ toYaml .Values.commonAnnotations }}
{{- end }}
helm.sh/chart: {{ include "portkey.chart" . }}
{{ include "portkey.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "portkey.selectorLabels" -}}
app.kubernetes.io/name: {{ include "portkey.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
HTTP/HTTPS protocol
*/}}
{{- define "portkey.containerProtocol" -}}
{{ default "http" .Values.config.containerProtocol }}
{{- end }}

{{/*
Validate that the JWT private key is set when the chart manages the secret.
Skipped when an existing secret is supplied via config.existingSecretName.
*/}}
{{- define "portkey.validateJwtPrivateKey" -}}
{{- if not .Values.config.existingSecretName }}
{{- if not .Values.config.jwtPrivateKey }}
{{- fail "config.jwtPrivateKey must not be empty. Set a strong secret used for signing the frontend JWT tokens, or provide it via config.existingSecretName." }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Validate that exactly one authentication mode is selected.
Either config.oauth.enabled (SSO) or config.noAuth.enabled must be true, but not both.
Enabling neither leaves the app without an auth mode; enabling both produces an
invalid/ambiguous configuration (e.g. AUTH_MODE concatenates to "SSONO_AUTH").
*/}}
{{- define "portkey.validateAuthMode" -}}
{{- if and .Values.config.oauth.enabled .Values.config.noAuth.enabled }}
{{- fail "Both config.oauth.enabled and config.noAuth.enabled are true. Exactly one authentication mode must be selected: set config.oauth.enabled=true for SSO, or config.noAuth.enabled=true to run without authentication." }}
{{- end }}
{{- if and (not .Values.config.oauth.enabled) (not .Values.config.noAuth.enabled) }}
{{- fail "No authentication mode selected. Set config.oauth.enabled=true to use SSO, or explicitly opt into config.noAuth.enabled=true to run without authentication." }}
{{- end }}
{{- end }}

{{/*
Name of the secret containing the secrets for this chart. This can be overridden by a secrets file created by
the user or some other secret provisioning mechanism
*/}}
{{- define "portkey.secretsName" -}}
{{- include "portkey.validateJwtPrivateKey" . -}}
{{- include "portkey.validateAuthMode" . -}}
{{- if .Values.config.existingSecretName }}
{{- .Values.config.existingSecretName }}
{{- else }}
{{- include "portkey.fullname" . }}-secrets
{{- end }}
{{- end }}

{{/*
Name of the secret containing the secrets for redis. This can be overridden by a secrets file created by
the user or some other secret provisioning mechanism
*/}}
{{- define "portkey.redisSecretsName" -}}
{{- if .Values.redis.external.existingSecretName }}
{{- .Values.redis.external.existingSecretName }}
{{- else }}
{{- include "portkey.fullname" . }}-{{ .Values.redis.name }}
{{- end }}
{{- end }}

{{/*
Name of the secret containing the secrets for clickhouse. This can be overridden by a secrets file created by
the user or some other secret provisioning mechanism
*/}}
{{- define "portkey.clickhouseSecretsName" -}}
{{- if .Values.clickhouse.external.existingSecretName }}
{{- .Values.clickhouse.external.existingSecretName }}
{{- else }}
{{- include "portkey.fullname" . }}-{{ .Values.clickhouse.name }}
{{- end }}
{{- end }}

{{/*
Secret name for the old in-cluster ClickHouse during migration.
Falls back to the migration oldCredentials secret, then to the main clickhouse secret.
*/}}
{{- define "portkey.clickhouseOldSecretsName" -}}
{{- if and .Values.clickhouse.migration.enabled .Values.clickhouse.migration.oldCredentials.existingSecretName }}
{{- .Values.clickhouse.migration.oldCredentials.existingSecretName }}
{{- else }}
{{- include "portkey.clickhouseSecretsName" . }}
{{- end }}
{{- end }}

{{/*
Name of the secret containing the secrets for mysql. This can be overridden by a secrets file created by
the user or some other secret provisioning mechanism
*/}}
{{- define "portkey.mysqlSecretsName" -}}
{{- if .Values.mysql.external.existingSecretName }}
{{- .Values.mysql.external.existingSecretName }}
{{- else }}
{{- include "portkey.fullname" . }}-{{ .Values.mysql.name }}
{{- end }}
{{- end }}
{{/*
Name of the secret containing the secrets for gateway. This can be overridden by a secrets file created by
the user or some other secret provisioning mechanism
*/}}
{{- define "portkey.gatewaySecretsName" -}}
{{- include "portkey.fullname" . }}-{{ .Values.gateway.name }}
{{- end }}

{{/*
Name of the Secret holding log storage credentials.
Overridable via logStorage.existingSecretName.
*/}}
{{- define "portkey.logStoreSecretsName" -}}
{{- if .Values.logStorage.existingSecretName }}
{{- .Values.logStorage.existingSecretName }}
{{- else }}
{{- include "portkey.gatewaySecretsName" . }}
{{- end }}
{{- end }}

{{/*
Name of the Secret holding bedrockAssumed credentials.
Overridable via bedrockAssumed.existingSecretName; otherwise the keys
live in the chart-managed gateway Secret.
*/}}
{{- define "portkey.bedrockSecretsName" -}}
{{- if .Values.bedrockAssumed.existingSecretName }}
{{- .Values.bedrockAssumed.existingSecretName }}
{{- else }}
{{- include "portkey.gatewaySecretsName" . }}
{{- end }}
{{- end }}

{{/*
The backend grants system-user access to holders of this secret, so the publicly
known former default is rejected. lookup is empty under `helm template`; there the
non-optional secretKeyRef fails the pod instead.
*/}}
{{- define "portkey.validateClientAuth" -}}
{{- $publicDefault := "client_auth-PRIVATE_SEVICE" }}
{{- if .Values.config.existingSecretName }}
{{- $secret := lookup "v1" "Secret" .Release.Namespace .Values.config.existingSecretName }}
{{- if $secret }}
{{- $clientAuth := index ($secret.data | default dict) "PORTKEY_CLIENT_AUTH" | default "" | b64dec | trim }}
{{- if or (not $clientAuth) (eq $clientAuth $publicDefault) (gt (len $clientAuth) 50) }}
{{- fail (printf "Secret %s must contain a non-empty PORTKEY_CLIENT_AUTH of at most 50 characters that is not the former built-in default. Generate a strong random value (e.g. `openssl rand -hex 24`)." .Values.config.existingSecretName) }}
{{- end }}
{{- end }}
{{- else }}
{{- $clientAuth := .Values.config.defaultGatewayClientAuth | default "" | toString | trim }}
{{- if or (not $clientAuth) (eq $clientAuth $publicDefault) (gt (len $clientAuth) 50) }}
{{- fail "config.defaultGatewayClientAuth must be set to a strong random value of at most 50 characters (e.g. `openssl rand -hex 24`) that is not the former built-in default, or provided as PORTKEY_CLIENT_AUTH via config.existingSecretName." }}
{{- end }}
{{- end }}
{{- end }}

{{- define "portkey.clientAuthValue" -}}
{{- include "portkey.validateClientAuth" . -}}
{{- if .Values.config.existingSecretName -}}
valueFrom:
  secretKeyRef:
    name: {{ include "portkey.secretsName" . }}
    key: PORTKEY_CLIENT_AUTH
{{- else -}}
value: {{ .Values.config.defaultGatewayClientAuth | quote }}
{{- end }}
{{- end }}

{{- define "portkey.clientAuthEnv" -}}
- name: PORTKEY_CLIENT_AUTH
  {{- include "portkey.clientAuthValue" . | nindent 2 }}
{{- end }}

{{/*
Template containing common environment variables that are used by several services.
*/}}
{{- define "portkey.commonEnv" -}}
{{- include "portkey.clientAuthEnv" . }}
- name: REDIS_URL
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_connection_url
- name: REDIS_TLS_ENABLED
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_tls_enabled
- name: REDIS_MODE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_mode
- name: CACHE_STORE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_store
- name: CLICKHOUSE_DATABASE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_db
- name: CLICKHOUSE_HOST
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_host
- name: CLICKHOUSE_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_port
- name: CLICKHOUSE_NATIVE_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_native_port
- name: CLICKHOUSE_USER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_user
- name: CLICKHOUSE_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_password
- name: CLICKHOUSE_TLS
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_tls
- name: CLICKHOUSE_REPLICATION_ENABLED
  value: {{ .Values.clickhouse.external.replicationEnabled | toString | quote }}
- name: CLICKHOUSE_SHARDING_ENABLED
  value: {{ .Values.clickhouse.external.shardingEnabled | toString | quote }}
- name: CLICKHOUSE_CLUSTER_NAME
  value: {{ .Values.clickhouse.external.clusterName | quote }}
- name: DB_NAME
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_db
- name: DB_HOST
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_host
- name: DB_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_port
- name: DB_USER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_user
- name: DB_PASS
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_password
{{- if .Values.mysql.external.ssl.enabled }}
- name: DB_SSL
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_ssl_mode
{{- end }}
{{ if not .Values.mysql.external.enabled }}
- name: MYSQL_ROOT_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.mysqlSecretsName" . }}
      key: mysql_root_password
{{- end }}

{{- if .Values.config.oauth.enabled }}
- name: AUTH_MODE
  value: "SSO"
- name: AUTH_SSO_TYPE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthType
      optional: true
- name: OIDC_ISSUER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthIssuerUrl
      optional: true
- name: OIDC_CLIENTID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthClientId
      optional: true
- name: OIDC_CLIENT_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthClientSecret
      optional: true
- name: OIDC_REDIRECT_URI
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthRedirectURI
      optional: true
- name: SAML_METADATA_XML
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthMetadataXml
      optional: true
{{- /* Plain value from values.yaml wins (works with or without existingSecretName); otherwise read the optional secret key. */}}
- name: VERIFIED_EMAIL_DOMAINS
{{- with .Values.config.oauth.verifiedEmailDomains }}
  value: {{ (kindIs "slice" .) | ternary (join "," .) (toString .) | quote }}
{{- else }}
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: oauthVerifiedEmailDomains
      optional: true
{{- end }}
{{- end }}
{{- if .Values.config.noAuth.enabled }}
- name: AUTH_MODE
  value: "NO_AUTH"
{{- end }}
- name: JWT_PRIVATE_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: jwtPrivateKey

{{- if .Values.config.smtp.enabled }}
- name: SMTP_MAIL
  value: "ON"
- name: SMTP_HOST
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: smtpHost
- name: SMTP_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: smtpPort
- name: SMTP_USER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: smtpUser
- name: SMTP_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: smtpPassword
- name: SMTP_FROM
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.secretsName" . }}
      key: smtpFrom
{{- end }}
{{- end }}

{{- define "logStore.commonEnv" -}}
- name: LOG_STORE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStore
      optional: true
{{- if .Values.logStorage.mongo.enabled}}
- name: MONGO_DB_CONNECTION_URL
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: mongoConnectionUrl
      optional: true
- name: MONGO_DATABASE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: mongoDatabase
      optional: true
- name: MONGO_COLLECTION_NAME
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: mongoGenerationsCollection
      optional: true
- name: MONGO_GENERATION_HOOKS_COLLECTION_NAME
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: mongoHooksCollection
      optional: true
{{- end }}
{{- if or .Values.logStorage.s3Compat.enabled }}
- name: LOG_STORE_BASEPATH
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreBasePath
      optional: true
{{- end }}      
{{- if or .Values.logStorage.s3Compat.enabled .Values.logStorage.s3Assume.enabled }}
- name: LOG_STORE_ACCESS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreAccessKey
      optional: true
- name: LOG_STORE_SECRET_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreSecretKey
      optional: true
- name: LOG_STORE_REGION
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreRegion
- name: LOG_STORE_GENERATIONS_BUCKET
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreGenerationsBucket
{{- end }}
{{- if .Values.logStorage.s3Assume.enabled }}
- name: LOG_STORE_AWS_ROLE_ARN
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreAwsRoleArn
      optional: true
- name: LOG_STORE_AWS_EXTERNAL_ID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: logStoreExternalId
      optional: true
{{- end }}
{{- if .Values.logStorage.azure.enabled}}
- name: AZURE_AUTH_MODE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: azureAuthMode
- name: AZURE_MANAGED_CLIENT_ID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: azureManagedClientId
      optional: true
- name: AZURE_ENTRA_CLIENT_ID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.gatewaySecretsName" . }}
      key: azureEntraClientId
- name: AZURE_ENTRA_CLIENT_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.gatewaySecretsName" . }}
      key: azureEntraClientSecret
- name: AZURE_ENTRA_TENANT_ID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.gatewaySecretsName" . }}
      key: azureEntraTenantId
- name: AZURE_STORAGE_ACCOUNT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: azureStorageAccount
- name: AZURE_STORAGE_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: azureStorageKey
      optional: true
- name: AZURE_STORAGE_CONTAINER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.logStoreSecretsName" . }}
      key: azureStorageContainer
{{- end }}
{{- end }}

{{- define "gateway.commonEnv" -}}
{{- include "logStore.commonEnv" . }}
{{ include "portkey.clientAuthEnv" . }}
{{- if .Values.bedrockAssumed.enabled }}
- name: AWS_ASSUME_ROLE_ACCESS_KEY_ID
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.bedrockSecretsName" . }}
      key: bedrockAssumedAccessKey
- name: AWS_ASSUME_ROLE_SECRET_ACCESS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.bedrockSecretsName" . }}
      key: bedrockAssumedSecretKey
- name: AWS_ASSUME_ROLE_REGION
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.bedrockSecretsName" . }}
      key: bedrockAssumedRegion
{{- end }}
- name: ALBUS_BASEPATH
  value: {{ include "portkey.backendURL" . }}
- name: ANALYTICS_STORE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: store
- name: ANALYTICS_STORE_DATABASE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_db
- name: ANALYTICS_STORE_ENDPOINT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_host
- name: ANALYTICS_STORE_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_port
- name: ANALYTICS_STORE_NATIVE_PORT
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_native_port
- name: ANALYTICS_STORE_USER
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_user
- name: ANALYTICS_STORE_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_password
- name: ANALYTICS_STORE_TLS
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_tls
- name: ANALYTICS_STORE_REPLICATION_ENABLED
  value: {{ .Values.clickhouse.external.replicationEnabled | toString | quote }}
- name: ANALYTICS_STORE_SHARDING_ENABLED
  value: {{ .Values.clickhouse.external.shardingEnabled | toString | quote }}
- name: ANALYTICS_STORE_CLUSTER_NAME
  value: {{ .Values.clickhouse.external.clusterName | quote }}
- name: ANALYTICS_DB
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.clickhouseSecretsName" . }}
      key: clickhouse_db
- name: ANALYTICS_LOG_TABLE
  value: "$(ANALYTICS_DB).generations"
- name: ANALYTICS_FEEDBACK_TABLE
  value: "$(ANALYTICS_DB).feedbacks"
- name: REDIS_URL
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_connection_url
- name: REDIS_TLS_ENABLED
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_tls_enabled
- name: REDIS_MODE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_mode
- name: CACHE_STORE
  valueFrom:
    secretKeyRef:
      name: {{ include "portkey.redisSecretsName" . }}
      key: redis_store
{{- end }}

{{- define "backend.serviceAccountName" -}}
{{- if .Values.backend.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.backend.name) .Values.backend.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.backend.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "dataservice.serviceAccountName" -}}
{{- if .Values.dataservice.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.dataservice.name) .Values.dataservice.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.dataservice.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "clickhouse.serviceAccountName" -}}
{{- if .Values.clickhouse.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.clickhouse.name) .Values.clickhouse.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.clickhouse.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "mysql.serviceAccountName" -}}
{{- if .Values.mysql.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.mysql.name) .Values.mysql.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.mysql.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "frontend.serviceAccountName" -}}
{{- if .Values.frontend.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.frontend.name) .Values.frontend.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.frontend.serviceAccount.name }}
{{- end -}}
{{- end -}}


{{- define "redis.serviceAccountName" -}}
{{- if .Values.redis.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.redis.name) .Values.redis.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.redis.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "gateway.serviceAccountName" -}}
{{- if .Values.gateway.serviceAccount.create -}}
    {{ default (printf "%s-%s" (include "portkey.fullname" .) .Values.gateway.name) .Values.gateway.serviceAccount.name | trunc 63 | trimSuffix "-" }}
{{- else -}}
    {{ default "default" .Values.gateway.serviceAccount.name }}
{{- end -}}
{{- end -}}

{{- define "apm.commonEnv" -}}
- name: ENABLE_APM
  value: {{ if .Values.apm.enabled }} "true" {{ else }} "false" {{ end }}
- name: ENABLE_GRAFANA
  value: {{ if .Values.apm.grafana.enabled }} "true" {{ else }} "false" {{ end }}
- name: ENABLE_PROMETHEUS
  value: {{ if .Values.apm.grafana.prometheus.enabled }} "true" {{ else }} "false" {{ end }}
{{- if .Values.apm.grafana.prometheus.enabled }}
- name: PROMETHEUS_GATEWAY_URL
  value: {{ .Values.apm.grafana.prometheus.host }}
- name: PROMETHEUS_GATEWAY_AUTH
  value: {{ .Values.apm.grafana.prometheus.auth }}
{{- end }}
- name: PROMETHEUS_PUSH_ENABLED
  value: {{ if .Values.apm.grafana.prometheus.pushEnabled }} "true" {{ else }} "false" {{ end }}
- name: ENABLE_LOKI
  value: {{ if .Values.apm.grafana.loki.enabled }} "true" {{ else }} "false" {{ end }}
{{- if .Values.apm.grafana.loki.enabled }}
- name: LOKI_HOST
  value: {{ .Values.apm.grafana.loki.host }}
- name: LOKI_AUTH
  value: {{ .Values.apm.grafana.loki.auth }}
{{- end }}
- name: LOKI_PUSH_ENABLED
  value: {{ if .Values.apm.grafana.loki.pushEnabled }} "true" {{ else }} "false" {{ end }}
{{- end }}

{{- define "logStorage.encryptionSettings.commonEnv" -}}
{{- if .Values.logStorage.encryptionSettings.enabled }}
- name: SSE_ENCRYPTION_TYPE
  value: {{ .Values.logStorage.encryptionSettings.SSE_ENCRYPTION_TYPE }}
- name: KMS_KEY_ID
  value: {{ .Values.logStorage.encryptionSettings.KMS_KEY_ID }}
- name: KMS_BUCKET_KEY_ENABLED
  value: {{ .Values.logStorage.encryptionSettings.KMS_BUCKET_KEY_ENABLED }}
- name: KMS_ENCRYPTION_CONTEXT
  value: {{ .Values.logStorage.encryptionSettings.KMS_ENCRYPTION_CONTEXT }}
- name: KMS_ENCRYPTION_ALGORITHM
  value: {{ .Values.logStorage.encryptionSettings.KMS_ENCRYPTION_ALGORITHM }}  
- name: KMS_ENCRYPTION_CUSTOMER_KEY
  value: {{ .Values.logStorage.encryptionSettings.KMS_ENCRYPTION_CUSTOMER_KEY }}
- name: KMS_ENCRYPTION_CUSTOMER_KEY_MD5
  value: {{ .Values.logStorage.encryptionSettings.KMS_ENCRYPTION_CUSTOMER_KEY_MD5 }}
{{- end }}
{{- end }}

{{- define "portkey.backendURL" -}}
{{- include "portkey.containerProtocol" . }}://{{ include "portkey.fullname" . }}-{{ .Values.backend.name }}.{{.Release.Namespace}}.svc.cluster.local:{{ .Values.backend.service.port }}
{{- end -}}

{{- define "portkey.frontendURL" -}}
{{- include "portkey.containerProtocol" . }}://{{ include "portkey.fullname" . }}-{{ .Values.frontend.name }}.{{.Release.Namespace}}.svc.cluster.local:{{ .Values.frontend.service.httpPort }}
{{- end -}}

{{- define "portkey.dataserviceURL" -}}
{{- include "portkey.containerProtocol" . }}://{{ include "portkey.fullname" . }}-{{ .Values.dataservice.name }}.{{.Release.Namespace}}.svc.cluster.local:{{ .Values.dataservice.service.port }}
{{- end -}}

{{- define "portkey.gatewayURL" -}}
{{- include "portkey.containerProtocol" . }}://{{ include "portkey.fullname" . }}-{{ .Values.gateway.name }}.{{.Release.Namespace}}.svc.cluster.local:{{ .Values.gateway.service.port }}
{{- end -}}

{{- define "portkey.mcpURL" -}}
{{- include "portkey.containerProtocol" . }}://{{ include "portkey.fullname" . }}-{{ .Values.gateway.name }}.{{.Release.Namespace}}.svc.cluster.local:{{ .Values.mcp.containerPort }}
{{- end -}}
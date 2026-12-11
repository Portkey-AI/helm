# Configuration

Portkey uses Helm charts for deployment. Here are the key configuration settings you need to consider when setting up your private deployment. In this example we will be using 
- AWS S3 for blob storage
- Internal Mysql for database
- Internal Redis for caching
- Internal ClickHouse for analytics

You can choose any other supported blob storage, database and caching options. More about configuration options [here](./advanedConfigurations.md).

### Image Configuration

These will be provided by the Portkey team once you have purchased a license key.

```yaml
imageCredentials:
  - name: portkeyenterpriseregistrycredentials
    create: true
    registry: https://index.docker.io/v1/
    username: <your_username>
    password: <your_password>
```

Ensure you replace `your_username` and `your_password` with your actual Docker registry credentials. Its safe to use latest tag for all Portkey images (unless there is a specific tag shared with you).

### Basic Configuration

```yaml
config:
  logStore: "s3"
  jwtPrivateKey: ""   # Required: set a strong secret, or provide it via config.existingSecretName
  defaultGatewayClientAuth: ""   # Required: strong random secret, or provide PORTKEY_CLIENT_AUTH via config.existingSecretName
  noAuth:
    enabled: false
```
-  Set the log store as s3
- JWT Private Key is required for session management. The chart fails to render if `config.jwtPrivateKey` is empty and `config.existingSecretName` is not set, so set a strong secret (or provide it via `config.existingSecretName`).
- Client auth is the shared secret the gateway and dataservice use to authenticate to the backend. The chart fails to render if `config.defaultGatewayClientAuth` is empty, longer than 50 characters, or set to the former built-in default `client_auth-PRIVATE_SEVICE`. Generate one with `openssl rand -hex 24`. With `config.existingSecretName`, the Secret must contain a `PORTKEY_CLIENT_AUTH` key meeting the same rules; the chart can only verify it when the Secret exists at `helm install`/`helm upgrade` time, not under `helm template` (e.g. Argo CD).
- If you are installing for the first time you should set noAuth.enabled true. This will allow you to access the application without any authentication, post which you should configure OAuth and switch it on.
- Strongly recommended to use OAuth for authentication in production.

### Blob Storage Configuration

```yaml
logStorage:
  logStore: "s3"
  s3Compat:
    enabled: true
    LOG_STORE_ACCESS_KEY: ""
    LOG_STORE_SECRET_KEY: ""
    LOG_STORE_REGION: ""
    LOG_STORE_GENERATIONS_BUCKET: ""
```

Replace the AWS credentials and bucket information with your actual S3 storage details.

### Database Configurations

#### MySQL

```yaml
mysql:
  external:
    enabled: false
    user: ""
    password: ""
    database: ""
    rootPassword: ""
```
The credentials passed here will be used for the internal mysql instance.

#### Redis

> **Note**: Minimum supported Redis version is **6.2**.

```yaml
redis:
  external:
    enabled: false
```
No additional configuration needed for redis.

#### ClickHouse

```yaml
clickhouse:
  external:
    enabled: false
    user: "<clickhouse-username>"
    password: "<clickhouse-password>"
```
The credentials passed here will be used for the internal clickhouse instance.

### Resource Allocation

You can adjust resource allocation for each component. Here's an example for the backend:

```yaml
backend:
  deployment:
    resources:
      limits:
        cpu: 1000m
        memory: 1Gi
      requests:
        cpu: 200m
        memory: 500Mi
```

Similar resource configurations can be set for other components like frontend, gateway, and databases.
Remember to adjust these configurations based on your specific requirements and infrastructure capabilities. It's recommended to start with these settings and fine-tune based on your usage and performance needs.

NEXT: [Installation](./installation.md)

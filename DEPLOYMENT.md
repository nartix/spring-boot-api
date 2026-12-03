# Spring Boot deployment on OVH

The OVH Compose service uses AppRole `spring-boot-api-ovh-production` on the
standard `approle` mount. It has the `spring-boot-api-ferozfaiz-com` policy
for its existing Vault configuration. Spring Cloud Vault obtains and renews
its own session.

## Prepare the deployment

Copy `.env.example` to a private `.env` and set `VAULT_ADDRESS` to the
production Vault URL. The API binds to `127.0.0.1:19091` by default.

Provision the deployment's existing RoleID and its SecretID through your
credential delivery process. Store them as `credentials/role-id` and
`credentials/secret-id` at the repository root, with the directory set to
`0700` and the files to `0600`. Compose mounts these files read-only. The
files are excluded from Git and the image build context.

The Compose launcher passes the mounted values to Spring Cloud Vault. It
waits for a successful response from Vault's `/v1/sys/health` before starting
Java so a sealed or unreachable Vault does not cause repeated JVM startups.
Spring fails fast if it cannot load its Vault configuration after launching.

## Redeploy and verify

Run from this checkout and keep the Compose project name `spring-boot-api`.

```sh
docker compose -p spring-boot-api -f docker-compose.prod.yml config --quiet
docker compose -p spring-boot-api -f docker-compose.prod.yml build spring-boot-api
docker compose -p spring-boot-api -f docker-compose.prod.yml up -d --no-build --pull never
docker compose -p spring-boot-api -f docker-compose.prod.yml ps
curl -fsS http://127.0.0.1:19091/actuator/health
curl -fsS https://spring-boot-api.ferozfaiz.com/actuator/health
```

Both health endpoints should report `UP`. After an OVH reboot, Docker uses
the existing restart policy and runs the Vault readiness check again. For
a SecretID rotation, deliver the replacement file and recreate the service
so Docker remounts it. Verify `UP` before revoking the old SecretID by its
accessor.

```sh
docker compose -p spring-boot-api -f docker-compose.prod.yml up -d --no-deps --no-build --pull never --force-recreate spring-boot-api
```

The [Cloudflare deployment](cloudflare/README.md) has its own token-based
configuration and uses the image's default entrypoint.

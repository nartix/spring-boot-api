#!/bin/sh
set -eu

role_id=$(cat /run/secrets/vault-role-id)
secret_id=$(cat /run/secrets/vault-secret-id)
if [ -z "$role_id" ] || [ -z "$secret_id" ]; then
    echo "Vault AppRole requires nonempty RoleID and SecretID files." >&2
    exit 1
fi
export SPRING_CLOUD_VAULT_APPROLE_ROLEID="$role_id"
export SPRING_CLOUD_VAULT_APPROLE_SECRETID="$secret_id"

command -v wget >/dev/null
vault_health="${VAULT_ADDRESS%/}/v1/sys/health"
if ! wget -q -O /dev/null --timeout=5 --tries=1 "$vault_health"; then
    echo "Waiting for Vault to become ready before starting Spring Boot."
    until wget -q -O /dev/null --timeout=5 --tries=1 "$vault_health"; do
        sleep 5
    done
fi

exec java -jar app.jar

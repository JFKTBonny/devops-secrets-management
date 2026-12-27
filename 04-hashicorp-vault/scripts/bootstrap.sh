#!/bin/sh
# Operator setup for the lab. Safe to run more than once.
# Runs inside the vault container, which has sh but not bash.
set -eu

: "${VAULT_ADDR:?}" "${VAULT_TOKEN:?}" "${POSTGRES_PASSWORD:?}"
POSTGRES_HOST=${POSTGRES_HOST:-postgres}
LAB_DIR=${LAB_DIR:-/lab}

random() {
  head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'
}

echo "==> Policy"
vault policy write demo-app "$LAB_DIR/policies/demo-app.hcl"

echo "==> Static secrets (KV v2, mounted at secret/ in dev mode)"
# "key=-" reads the value from stdin, which keeps it out of the process list.
for app in demo-app other-app; do
  if ! vault kv get "secret/$app/config" >/dev/null 2>&1; then
    random | vault kv put "secret/$app/config" api_key=- >/dev/null
  fi
done

echo "==> Dynamic database credentials"
if ! vault read sys/mounts/database >/dev/null 2>&1; then
  vault secrets enable database
fi
printf '%s' "$POSTGRES_PASSWORD" | vault write database/config/demo \
  plugin_name=postgresql-database-plugin \
  allowed_roles=demo-app \
  connection_url="postgresql://{{username}}:{{password}}@${POSTGRES_HOST}:5432/demo?sslmode=disable" \
  username=vault_admin \
  password=-

vault write database/roles/demo-app \
  db_name=demo \
  default_ttl=15m \
  max_ttl=1h \
  creation_statements="CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}'; GRANT SELECT ON ALL TABLES IN SCHEMA public TO \"{{name}}\";"

echo "==> AppRole login for the app"
if ! vault read sys/auth/approle >/dev/null 2>&1; then
  vault auth enable approle
fi
vault write auth/approle/role/demo-app \
  token_policies=demo-app \
  token_ttl=20m \
  token_max_ttl=1h \
  secret_id_ttl=10m \
  secret_id_num_uses=1

echo "Done. Next: sh $LAB_DIR/scripts/app-demo.sh"

#!/bin/sh
# Logs in as demo-app and shows what it can and cannot reach.
set -eu

: "${VAULT_ADDR:?}" "${VAULT_TOKEN:?}"

# A deployment system would do this part and hand both values to the app.
role_id=$(vault read -field=role_id auth/approle/role/demo-app/role-id)
secret_id=$(vault write -f -field=secret_id auth/approle/role/demo-app/secret-id)

# From here on, act only as the app.
unset VAULT_TOKEN
app_token=$(printf '%s' "$secret_id" |
  vault write -field=token auth/approle/login role_id="$role_id" secret_id=-)
export VAULT_TOKEN="$app_token"
trap 'vault token revoke -self >/dev/null 2>&1 || true' EXIT

echo "==> 1. Static secret"
api_key=$(vault kv get -field=api_key secret/demo-app/config)
echo "api_key received (${#api_key} characters)"

echo "==> 2. Dynamic database user"
db_user=$(vault read -field=username database/creds/demo-app)
echo "issued database user: $db_user"

echo "==> 3. Another app's secret"
if vault kv get secret/other-app/config >/dev/null 2>&1; then
  echo "ERROR: access should have been denied" >&2
  exit 1
fi
echo "denied, as expected"

# Revoking a token also revokes its leases, so pause to let you look around.
if [ -t 0 ]; then
  echo
  echo "The database user exists until this script ends."
  printf 'Try the psql command from the README in another terminal, then press Enter here. '
  read -r _
fi

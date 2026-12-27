#!/bin/sh
# Lets the demo-app service account read secret/demo-app/* in the in-cluster lab Vault.
# Piped into sh inside the Vault pod (see README). Safe to run more than once.
# Because the script itself arrives on stdin, commands that don't need input use </dev/null.
set -eu

random() {
  head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'
}

if ! vault read sys/auth/kubernetes >/dev/null 2>&1 </dev/null; then
  vault auth enable kubernetes </dev/null
fi

# In a pod, Vault uses its own service account to verify tokens.
vault write auth/kubernetes/config \
  kubernetes_host=https://kubernetes.default.svc </dev/null

vault policy write demo-app-k8s - <<'EOF'
path "secret/data/demo-app/*" {
  capabilities = ["read"]
}
EOF

vault write auth/kubernetes/role/demo-app \
  bound_service_account_names=demo-app \
  bound_service_account_namespaces=secrets-demo \
  audience=vault \
  token_policies=demo-app-k8s \
  token_ttl=10m </dev/null

if ! vault kv get secret/demo-app/config >/dev/null 2>&1 </dev/null; then
  # A JSON document on stdin keeps the values out of the process list.
  printf '{"DB_USER":"demo_app","DB_PASSWORD":"%s","API_KEY":"%s"}' "$(random)" "$(random)" |
    vault kv put secret/demo-app/config - >/dev/null
fi

echo "Vault is ready for External Secrets"

#!/usr/bin/env bash
# Lets one branch of one GitHub repo read secret/ci/* in Vault. Needs an operator login.
# Safe to run more than once.
set -euo pipefail

: "${VAULT_ADDR:?set VAULT_ADDR}"
: "${GITHUB_REPO:?set GITHUB_REPO to org/repo}"
branch=${GITHUB_BRANCH:-main}

if ! vault read sys/auth/jwt >/dev/null 2>&1; then
  vault auth enable jwt
fi

vault write auth/jwt/config \
  oidc_discovery_url=https://token.actions.githubusercontent.com \
  bound_issuer=https://token.actions.githubusercontent.com

vault policy write github-ci - <<'EOF'
path "secret/data/ci/*" {
  capabilities = ["read"]
}
EOF

vault write auth/jwt/role/github-ci - <<EOF
{
  "role_type": "jwt",
  "user_claim": "repository",
  "bound_audiences": ["$VAULT_ADDR"],
  "bound_claims": { "sub": "repo:$GITHUB_REPO:ref:refs/heads/$branch" },
  "token_policies": ["github-ci"],
  "token_ttl": "10m"
}
EOF

echo "Ready for $GITHUB_REPO on $branch. Audience: $VAULT_ADDR"

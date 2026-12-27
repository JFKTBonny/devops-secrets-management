#!/usr/bin/env bash
# Fails if a file that should be encrypted, or should not be tracked, is in the Git index.
# Reads staged content (not the working copy), so it checks what would be committed.
# Exit codes: 0 = clean, 1 = problem found, anything else = the check could not run.
set -euo pipefail

if ! root=$(git rev-parse --show-toplevel); then
  echo "ERROR: cannot check, this is not a Git repository (run git init first)" >&2
  exit 2
fi
cd "$root"
failed=0

fail() {
  echo "ERROR: $1" >&2
  failed=1
}

# Succeeds if the YAML on stdin was encrypted by sops and no value was left in plaintext.
# In a Kubernetes Secret, only data and stringData have to be encrypted.
sops_encrypted() {
  local content
  content=$(cat)
  grep -Eq '^ +mac: ENC\[' <<<"$content" || return 1

  local secret_only=0
  if is_k8s_secret <<<"$content"; then secret_only=1; fi

  awk -v secret_only="$secret_only" '
    { sub(/\r$/, "") }
    /^[^ #-]/ { top = $0; sub(/:.*/, "", top) }
    /^[ \t]*(#|$)/ || /^---/ || top == "sops" { next }
    secret_only && top != "data" && top != "stringData" { next }
    {
      value = $0
      sub(/^[ \t]*(- +)*/, "", value)
      if (value ~ /^[^ ]+_unencrypted:/) next
      if (value !~ /^ENC\[/) sub(/^("[^"]*"|\047[^\047]*\047|[^:]*):[ \t]*/, "", value)
      # sops leaves empty values as they are.
      if (value ~ /^(ENC\[.*|""|null|\{\}|\[\])?$/) next
      plaintext = 1
    }
    END { exit plaintext }
  ' <<<"$content"
}

# A manifest that only refers to a Secret (indented "kind: Secret") does not count.
is_k8s_secret() {
  local content
  content=$(cat)
  grep -Eq "^kind:[[:space:]]*[\"']?Secret[\"']?[[:space:]]*(#.*)?$" <<<"$content" &&
    grep -Eq '^(data|stringData):' <<<"$content"
}

# A file rather than a pipe, so that a failure of git ls-files stops the script.
list=$(mktemp)
trap 'rm -f "$list"' EXIT
git ls-files -z >"$list"

while IFS= read -r -d '' file; do
  name=${file##*/}
  case "$name" in
    .env.example | *.example.yaml | *.example.yml | *.example.tfvars) ;;
    .env | .env.* | *.env)
      fail "$file: environment files must not be committed"
      ;;
    .vault_pass* | *.vault-password)
      fail "$file: Ansible Vault passwords must not be committed"
      ;;
    keys.txt | *.agekey | *.key | *.p12 | *.pfx | id_rsa | id_ed25519)
      fail "$file: private keys must not be committed"
      ;;
    *.tfstate | *.tfstate.* | *.tfplan | *.tfvars)
      fail "$file: Terraform state, plans and variable files can contain secrets"
      ;;
    vault.yml | vault.yaml)
      content=$(git show ":$file")
      [[ $content == "\$ANSIBLE_VAULT;"* ]] ||
        fail "$file: not encrypted with ansible-vault"
      ;;
    *.enc.yaml | *.enc.yml | secret.yaml | secret.yml | secrets.yaml | secrets.yml)
      content=$(git show ":$file")
      sops_encrypted <<<"$content" ||
        fail "$file: not encrypted with sops, or some values are still plaintext"
      ;;
    *.enc.json)
      content=$(git show ":$file")
      grep -Eq '"mac": *"ENC\[' <<<"$content" ||
        fail "$file: not encrypted with sops"
      ;;
    *.yaml | *.yml)
      content=$(git show ":$file")
      if is_k8s_secret <<<"$content" && ! sops_encrypted <<<"$content"; then
        fail "$file: plaintext Kubernetes Secret"
      fi
      ;;
  esac
done <"$list"

if [[ $failed -eq 0 ]]; then
  echo "OK: no plaintext secret files tracked"
fi
exit "$failed"

#!/usr/bin/env bash
# Tests check-encrypted.sh in temporary Git repos. Needs only Bash and Git.
# To test another copy of the script: CHECK=/path/to/script ./scripts/test-check-encrypted.sh
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
check=${CHECK:-$here/check-encrypted.sh}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# When run from a Git hook, these would point at the real repo.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE
export GIT_CEILING_DIRECTORIES=$work
# A file, because case_file runs in a pipeline subshell and variables set there are lost.
results=$work/results
: >"$results"

report() { # <description> <expected exit code> <actual exit code>
  if [[ $2 == "$3" ]]; then
    echo pass >>"$results"
  else
    echo "FAIL: $1 (expected exit $2, got $3)" >&2
    echo fail >>"$results"
  fi
}

# Stages one file, with its content from stdin, in a new repo and runs the check.
case_file() { # <expected exit code> <path> <description>
  local repo rc=0
  repo=$(mktemp -d "$work/repo.XXXXXX")
  git init -q "$repo"
  mkdir -p "$(dirname "$repo/$2")"
  cat >"$repo/$2"
  git -C "$repo" add -f -- "$2"
  (cd "$repo" && "$check") >/dev/null 2>&1 || rc=$?
  report "$2: $3" "$1" "$rc"
}

enc='ENC[AES256_GCM,data:AAAA,iv:BBBB,tag:CCCC,type:str]'
sops_block="sops:
    age:
        - recipient: age1example
          enc: |
            -----BEGIN AGE ENCRYPTED FILE-----
            AAAA
            -----END AGE ENCRYPTED FILE-----
    mac: $enc
    version: 3.13.3"
secret_head='apiVersion: v1
kind: Secret
metadata:
    name: demo-app'

# Must never be committed
for name in .env .env.local prod.env .vault_pass keys.txt my.agekey tls.key id_rsa \
  terraform.tfstate terraform.tfstate.backup prod.tfvars; do
  echo x | case_file 1 "$name" "forbidden file"
done

# Plaintext
echo 'P: hunter2' | case_file 1 a.enc.yaml "plaintext"
echo 'P: hunter2' | case_file 1 dir/secrets.yaml "plaintext"
echo 'P: hunter2' | case_file 1 "with space/secret.yml" "plaintext"
echo 'P: hunter2' | case_file 1 group_vars/all/vault.yml "plaintext"
echo '{"P": "hunter2"}' | case_file 1 a.enc.json "plaintext"
printf 'P: hunter2\nQ: %s\nsops: {}\n' "$enc" | case_file 1 a.enc.yaml "fake sops block"
printf 'P: hunter2\nQ: %s\n%s\n' "$enc" "$sops_block" | case_file 1 a.enc.yaml "partly encrypted"
printf 'P:\n    - %s\n    - hunter2\n%s\n' "$enc" "$sops_block" | case_file 1 a.enc.yaml "plaintext list item"
printf 'P: |\n    hunter2\n%s\n' "$sops_block" | case_file 1 a.enc.yaml "plaintext block"
printf '%s\nstringData:\n    P: hunter2\n' "$secret_head" | case_file 1 app.yaml "plaintext Secret"
printf '%s\ndata:\n    P: aHVudGVyMg==\n' "$secret_head" | case_file 1 app.yml "base64 Secret"
printf '%s\nstringData:\n    P: %s\n    Q: hunter2\n%s\n' "$secret_head" "$enc" "$sops_block" |
  case_file 1 k8s/app.enc.yaml "partly encrypted Secret"

# Allowed
echo 'P=__GENERATE__' | case_file 0 .env.example "example"
printf '%s\nstringData:\n    P: change-me\n' "$secret_head" | case_file 0 secret.example.yaml "example"
echo 'region = "x"' | case_file 0 dev.example.tfvars "example"
printf '%s\n6162\n' "\$ANSIBLE_VAULT;1.1;AES256" | case_file 0 group_vars/all/vault.yml "encrypted"
printf '#%s\nP: %s\nL:\n    - %s\nE: ""\n%s\n' "$enc" "$enc" "$enc" "$sops_block" |
  case_file 0 a.enc.yaml "encrypted"
printf "'quoted: key': %s\n%s\n" "$enc" "$sops_block" | case_file 0 a.enc.yaml "quoted key"
printf '{"P": "%s", "sops": {"mac": "%s"}}\n' "$enc" "$enc" | case_file 0 a.enc.json "encrypted"
printf '%s\nstringData:\n    P: %s\n%s\n' "$secret_head" "$enc" "$sops_block" |
  case_file 0 k8s/app.enc.yaml "encrypted Secret, metadata readable"
printf 'kind: SealedSecret\nspec:\n  encryptedData:\n    P: AgBG\n' | case_file 0 app.sealed.yaml "SealedSecret"
printf 'kind: ExternalSecret\nspec:\n  target:\n    name: x\n' | case_file 0 external-secret.yaml "ExternalSecret"
printf 'kind: HelmRelease\nspec:\n  valuesFrom:\n    - kind: Secret\n      name: x\n' |
  case_file 0 release.yaml "reference to a Secret"

# The check must not pass when it cannot run
mkdir "$work/not-a-repo"
rc=0
(cd "$work/not-a-repo" && "$check") >/dev/null 2>&1 || rc=$?
report "outside a Git repo" 2 "$rc"

git init -q "$work/broken"
echo garbage >"$work/broken/.git/index"
rc=0
(cd "$work/broken" && "$check") >/dev/null 2>&1 || rc=$?
report "unreadable Git index is an error" 1 "$((rc != 0))"

# The staged version counts, not the working copy
git init -q "$work/staged"
echo 'P: hunter2' >"$work/staged/a.enc.yaml"
git -C "$work/staged" add a.enc.yaml
printf 'P: %s\n%s\n' "$enc" "$sops_block" >"$work/staged/a.enc.yaml"
rc=0
(cd "$work/staged" && "$check") >/dev/null 2>&1 || rc=$?
report "plaintext staged, encrypted on disk" 1 "$rc"

passed=$(grep -c pass "$results" || true)
failures=$(grep -c fail "$results" || true)
echo "$passed passed, $failures failed"
[[ $failures -eq 0 && $passed -gt 0 ]]

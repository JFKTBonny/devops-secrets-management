#!/usr/bin/env bash
# Creates .env from .env.example in the given folder, replacing each
# __GENERATE__ with its own random value. Never overwrites an existing .env.
set -euo pipefail

dir=${1:?usage: init-env.sh <folder containing .env.example>}
source_file="$dir/.env.example"
target="$dir/.env"

[[ -f $source_file ]] || { echo "ERROR: $source_file not found" >&2; exit 1; }
[[ ! -e $target ]] || { echo "$target already exists, leaving it alone"; exit 0; }

umask 077 # readable by the owner only
output=""
while IFS= read -r line || [[ -n $line ]]; do
  if [[ $line != \#* && $line == *__GENERATE__* ]]; then
    value=$(openssl rand -hex 24)
    line=${line//__GENERATE__/$value}
  fi
  output+="$line"$'\n'
done <"$source_file"

printf '%s' "$output" >"$target"
echo "Created $target"

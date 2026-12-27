# 02 - Ansible Vault

Ansible Vault encrypts variable files with AES-256, so they can sit in Git beside your playbooks. It is a file encryption feature of Ansible and unrelated to HashiCorp Vault.

## Try it

The playbook runs against localhost and writes to `/tmp/demo-app`.

```bash
# 1. Create the vault password. It is ignored by Git.
(umask 077; openssl rand -base64 32 > .vault_pass)

# 2. Create the encrypted variables from the example, then replace both
#    change-me values. The playbook refuses to deploy the placeholders.
ansible-vault encrypt vault.example.yml --output group_vars/all/vault.yml
ansible-vault edit group_vars/all/vault.yml

# 3. Deploy.
ansible-playbook playbook.yml

# 4. Check the result: mode 600, readable only by you.
ls -l /tmp/demo-app/app.env
```

`group_vars/all/vault.yml` is now safe to commit. Its first line should begin with `$ANSIBLE_VAULT`.

## What to notice

- **Two variable files.** `vars.yml` is plaintext and maps `db_password` to `vault_db_password`. You can search for where a variable is used without decrypting anything.
- **`no_log: true` and `diff: false`** on the task that handles secrets. Without them, `-v` or `--diff` can print the values.
- **`mode: "0600"`** on the rendered file. Encryption in Git doesn't help if the file on the server is world-readable.

## Change the vault password

```bash
(umask 077; openssl rand -base64 32 > .vault_pass_new)
ansible-vault rekey --new-vault-password-file .vault_pass_new group_vars/all/vault.yml
mv .vault_pass_new .vault_pass
```

Rekeying doesn't protect old commits: anyone with the old password can still decrypt those. If the password leaked, rotate the secrets themselves too.

## Limits

One shared password unlocks the whole file, with no per-person access or read log. In CI, supply the password from the CI secret store. For per-environment passwords, use vault IDs (`--vault-id prod@prod-password-file`).

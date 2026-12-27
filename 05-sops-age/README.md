# 05 - SOPS with age

[SOPS](https://github.com/getsops/sops) encrypts the **values** in a YAML, JSON or .env file and leaves the keys readable, so Git diffs still make sense. [age](https://github.com/FiloSottile/age) supplies the encryption keys. There is no server to run.

## Try it

```bash
# 1. Create your key pair. This refuses to overwrite an existing file.
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt

# 2. Print your public key, and put it in .sops.yaml in place of both placeholders.
age-keygen -y "$SOPS_AGE_KEY_FILE"

# 3. Encrypt.
sops encrypt --filename-override secrets.enc.yaml secrets.example.yaml > secrets.enc.yaml

# 4. Edit in place. SOPS decrypts to a temporary file while the editor is open.
sops edit secrets.enc.yaml

# 5. Give the values to one command as environment variables.
sops exec-env secrets.enc.yaml 'python3 ../01-dotenv/app/check_config.py'
```

`secrets.enc.yaml` can be committed. `keys.txt` is a private key: back it up in a password manager and never commit it.

## Kubernetes manifests

Files matching `k8s/*.enc.yaml` have only `data` and `stringData` encrypted, so the kind, name and namespace stay readable:

```bash
mkdir -p k8s
sops encrypt --filename-override k8s/demo-app.enc.yaml \
  ../03-kubernetes-secrets/secret.example.yaml > k8s/demo-app.enc.yaml

sops decrypt k8s/demo-app.enc.yaml | kubectl apply -f -
```

Flux can decrypt SOPS files natively. Argo CD needs a plugin.

## Add or remove a teammate

Change the recipients in `.sops.yaml`, then update each file:

```bash
sops updatekeys secrets.enc.yaml
```

Someone who is removed can still decrypt old commits, so rotate the secrets as well.

## Limits

No read log, and access is all or nothing per file. For production, a cloud KMS key as recipient gives you central access control and a log of each decryption. SOPS supports AWS, GCP and Azure keys, and HashiCorp Vault, alongside age.

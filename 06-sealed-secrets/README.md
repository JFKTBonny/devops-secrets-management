# 06 - Sealed Secrets

A controller in the cluster holds a private key. You encrypt with its public key, commit the resulting `SealedSecret`, and only that cluster can turn it back into a normal Secret.

## Install

```bash
helm repo add sealed-secrets https://bitnami.github.io/sealed-secrets
helm install sealed-secrets sealed-secrets/sealed-secrets \
  --namespace kube-system \
  --set-string fullnameOverride=sealed-secrets-controller
```

The name override matches what the `kubeseal` CLI looks for by default. Install `kubeseal` from the [releases page](https://github.com/bitnami/sealed-secrets/releases).

## Try it

```bash
kubectl apply -f ../03-kubernetes-secrets/namespace.yaml
../scripts/init-env.sh ../01-dotenv

./seal.sh ../01-dotenv/.env > demo-app.sealed.yaml     # safe to commit
kubectl apply -f demo-app.sealed.yaml
kubectl -n secrets-demo get secret demo-app            # created by the controller
```

If you already created that Secret in lab 03, delete it first. By default the controller won't take over a Secret it didn't create.

## What to notice

- **No plaintext manifest reaches disk.** `seal.sh` pipes `kubectl create --dry-run=client` straight into `kubeseal`.
- **Name and namespace are part of the encryption.** Renaming a sealed secret or moving it to another namespace breaks it. This stops someone from unsealing it in a namespace they control.

## Back up the controller key

If you lose the cluster without this backup, every sealed secret in Git is unreadable:

```bash
(umask 077; kubectl -n kube-system get secret \
  -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > sealed-secrets-backup.key)
```

This file decrypts everything. `.gitignore` excludes `*.key`, but move it to offline or KMS-protected storage straight away. The controller adds a new key every 30 days by default, so repeat the backup.

## Limits

Each cluster has its own key, so the same secret must be sealed once per cluster. New keys apply only to newly sealed values and do not rotate your passwords.

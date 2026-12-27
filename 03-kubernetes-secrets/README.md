# 03 - Kubernetes Secrets

The built-in way to hand secrets to pods. Values are **base64-encoded, not encrypted**: anyone who can read the Secret, or an unencrypted copy of etcd, has the value. Treat this as the delivery step, and use 05, 06 or 07 to get values into the cluster.

## Try it

```bash
kubectl apply -f namespace.yaml

# Reuse the values generated in 01-dotenv. Nothing secret appears in shell history.
../scripts/init-env.sh ../01-dotenv
kubectl -n secrets-demo create secret generic demo-app --from-env-file=../01-dotenv/.env

kubectl apply -f rbac.yaml -f deployment.yaml
kubectl -n secrets-demo rollout status deployment/demo-app
kubectl -n secrets-demo logs deployment/demo-app      # lists the mounted files, not their contents
```

See for yourself that base64 is not protection:

```bash
kubectl -n secrets-demo get secret demo-app -o jsonpath='{.data.API_KEY}' | base64 -d; echo
```

Check who can read it:

```bash
kubectl -n secrets-demo auth can-i get secret/demo-app \
  --as=system:serviceaccount:secrets-demo:secret-reader     # yes
kubectl -n secrets-demo auth can-i list secrets \
  --as=system:serviceaccount:secrets-demo:secret-reader     # no
```

Clean up with `kubectl delete namespace secrets-demo`.

## What to notice

- **Mounted as files, not environment variables.** Mounted files update after the Secret changes. Environment variables stay the same until the pod restarts.
- **The pod has no API access.** Pods don't need RBAC to mount a Secret, so `automountServiceAccountToken` is `false`.
- **RBAC names one Secret.** `list` and `watch` are left out on purpose, because both return Secret contents.
- **Being able to create pods in a namespace is enough to read its Secrets**, by mounting them. Use separate namespaces as the boundary.

## Encryption at rest

Managed clusters differ, so check your provider's settings. On a self-managed cluster, pass [encryption-config.example.yaml](encryption-config.example.yaml) to the API server with `--encryption-provider-config`, then rewrite existing Secrets so they are encrypted:

```bash
kubectl get secrets --all-namespaces -o json | kubectl replace -f -
```

The example keeps its key on the control plane disk, which protects etcd backups but not a compromised control plane host. In production, prefer the `kms` provider.

[secret.example.yaml](secret.example.yaml) shows the manifest format. Never commit a filled-in copy.

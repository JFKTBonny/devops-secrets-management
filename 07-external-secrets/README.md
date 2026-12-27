# 07 - External Secrets Operator

[External Secrets Operator](https://external-secrets.io) (ESO) copies values from Vault, AWS, GCP, Azure and others into Kubernetes Secrets, and keeps them in sync. Git holds only a reference to the secret.

```
Vault  --->  ExternalSecret (reference, in Git)  --->  Kubernetes Secret  --->  Pod
```

ESO logs in to Vault with a Kubernetes service account token, so there is no Vault token to store in the cluster.

## Install

Vault runs inside the cluster here, in dev mode. The Docker lab in 04 won't work for this, because Vault must be able to reach the Kubernetes API.

```bash
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo add external-secrets https://charts.external-secrets.io
helm repo update

helm install vault hashicorp/vault --namespace vault --create-namespace \
  --set server.dev.enabled=true --set injector.enabled=false
helm install external-secrets external-secrets/external-secrets \
  --namespace external-secrets --create-namespace

kubectl -n vault wait --for=condition=Ready pod/vault-0 --timeout=180s
kubectl -n external-secrets rollout status deployment/external-secrets-webhook
```

## Try it

```bash
kubectl apply -f ../03-kubernetes-secrets/namespace.yaml -f ../03-kubernetes-secrets/rbac.yaml
kubectl -n vault exec -i vault-0 -- sh < configure-vault.sh

kubectl apply -f secret-store.yaml -f external-secret.yaml
kubectl -n secrets-demo get externalsecret demo-app      # STATUS should be SecretSynced
kubectl apply -f ../03-kubernetes-secrets/deployment.yaml
```

If you created the `demo-app` Secret by hand in lab 03, delete it first so that ESO owns it.

Change the value in Vault and watch it arrive within about a minute:

```bash
kubectl -n vault exec vault-0 -- vault kv patch secret/demo-app/config API_KEY=changed-in-lab
kubectl -n secrets-demo get secret demo-app -o jsonpath='{.data.API_KEY}' | base64 -d; echo
```

## What to notice

- **`SecretStore`, not `ClusterSecretStore`.** A cluster-wide store can be used from every namespace unless you restrict it.
- **The Vault role is bound to one service account in one namespace**, with a dedicated token audience.
- **Updating a Secret doesn't restart pods.** Mounted files update, but your app must reread them. Otherwise restart it, for example with [Reloader](https://github.com/stakater/Reloader).

To use AWS Secrets Manager as the source, see [aws-secret-store.example.yaml](aws-secret-store.example.yaml).

## Limits

The value ends up as a normal Kubernetes Secret, so everything in 03 about RBAC and encryption at rest still applies.

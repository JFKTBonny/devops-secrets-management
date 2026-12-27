# 04 - HashiCorp Vault

A server that stores secrets, controls access by policy, records each request when auditing is on, and can **create credentials on demand that expire by themselves**.

This lab runs Vault and Postgres in Docker and shows three things: static secrets (KV v2), an app login (AppRole), and dynamic database users.

> Dev mode only: data is in memory, there is no TLS, and it unseals itself. Never use this setup in production.

## Try it

```bash
../scripts/init-env.sh .                               # random lab credentials
docker compose up -d --wait
docker compose exec vault sh /lab/scripts/bootstrap.sh # configure Vault as an operator
docker compose exec vault sh /lab/scripts/app-demo.sh  # act as the application
```

`app-demo.sh` logs in as `demo-app` and:

1. reads its static secret
2. receives a Postgres user that is valid for 15 minutes
3. is refused access to another app's path

It then pauses. In a second terminal, see the temporary user in Postgres:

```bash
docker compose exec postgres psql -U vault_admin -d demo -c '\du'
```

Still in the second terminal, revoke every database credential issued to the app, as you would during an incident, and list the users again:

```bash
docker compose exec vault vault lease revoke -prefix database/creds/demo-app
```

The web UI is at http://127.0.0.1:8200. The token is `VAULT_DEV_ROOT_TOKEN_ID` in `.env`. Clean up with `docker compose down -v`.

## Files

| File | Purpose |
|---|---|
| `docker-compose.yml` | Vault in dev mode and Postgres, reachable only from your machine |
| `policies/demo-app.hcl` | What the app may read |
| `scripts/bootstrap.sh` | Operator steps: policy, KV data, database engine, AppRole. Safe to run again |
| `scripts/app-demo.sh` | What the app does at runtime |

## What to notice

- **KV v2 paths contain `data/`** in policies (`secret/data/demo-app/*`), although the CLI command is `vault kv get secret/demo-app/config`. This is a common cause of "permission denied".
- **Two parts to the login.** The role ID identifies the app. The secret ID is the sensitive half, so here it works once and expires in 10 minutes.
- **Dynamic beats static.** Each app instance gets its own database user, so a leak can be traced and revoked alone.

## Moving to production

- Run with TLS, integrated storage (Raft) on several nodes, and auto-unseal through a cloud KMS.
- Turn on at least two audit devices. If none of the enabled ones can record a request, Vault refuses it.
- Use the root token for initial setup only, then revoke it.
- Take Raft snapshots and test restoring one.
- Prefer platform identity (Kubernetes, AWS or JWT auth) to AppRole where you can, so there is no first secret to deliver. See 07 and 09.
- Give Vault's database account only the rights to manage roles, then run `vault write -f database/rotate-root/demo` so only Vault knows its password.
- Check the licence. Vault is source-available under the Business Source License. [OpenBao](https://github.com/openbao/openbao) is an open source fork.

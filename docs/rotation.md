# Rotating a secret

Rotation without downtime needs a period in which the old and new credentials both work.

1. **Create** the new credential beside the old one.
2. **Store** it in the source of truth (Vault, SOPS file, cloud manager).
3. **Roll out** to every consumer, and confirm that each one uses it.
4. **Revoke** the old credential.
5. **Watch** for authentication failures. They reveal consumers you didn't know about.

For a database that allows one password per user, keep two users (`demo_app_a` and `demo_app_b`) and alternate between them.

## How each method picks up a change

| Method | Update the value | Make apps use it |
|---|---|---|
| .env | Edit the file | Restart the process |
| Ansible Vault | `ansible-vault edit` | Run the playbook, restart the service |
| Kubernetes Secret | Update the Secret | Mounted files refresh; env vars need `kubectl rollout restart` |
| HashiCorp Vault, static | `vault kv put` | App rereads, or Vault Agent renders again |
| HashiCorp Vault, dynamic | Nothing to do | App requests new credentials before the lease ends |
| SOPS | `sops edit`, commit | Redeploy |
| Sealed Secrets | Seal again, commit | As for a Kubernetes Secret |
| External Secrets | Update the source | Syncs on `refreshInterval`, then as for a Kubernetes Secret |
| AWS Secrets Manager | Managed rotation or Lambda | App rereads; limit how long it caches |

## Encryption keys are different

Changing an Ansible Vault password, an age key or a Sealed Secrets key protects **future** versions only. Old commits can still be decrypted with the old key. If that key was exposed, rotate every secret it protected.

## When to rotate

- Immediately after any suspected exposure
- When someone with access leaves
- On a schedule for credentials that can't be made short-lived

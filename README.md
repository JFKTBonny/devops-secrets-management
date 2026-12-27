# devops-secrets-management

Hands-on examples of storing, delivering and rotating secrets with common DevOps tools. Every folder stands alone: a short README, working config, and the commands to try it.

The same fictional service, `demo-app`, is used throughout. It needs a database user, a database password and an API key, so you can compare how each method handles the same problem.

> No real secret belongs in this repo. Example files contain only placeholders.

## Methods

| Folder | Where the secret lives | Safe in Git? | Automatic rotation | Good fit |
|---|---|---|---|---|
| [01-dotenv](01-dotenv/) | Plaintext file on one machine | Only `.env.example` | No | Local development |
| [02-ansible-vault](02-ansible-vault/) | Encrypted file in Git | Yes, encrypted | No | Servers already managed by Ansible |
| [03-kubernetes-secrets](03-kubernetes-secrets/) | etcd | No, base64 is not encryption | No | The delivery point for pods, fed by 05, 06 or 07 |
| [04-hashicorp-vault](04-hashicorp-vault/) | Vault server | Never enters Git | Yes, with dynamic secrets | Many teams or apps, short-lived credentials, audit needs |
| [05-sops-age](05-sops-age/) | Encrypted file in Git | Yes, encrypted | No | Small teams, GitOps, no server to run |
| [06-sealed-secrets](06-sealed-secrets/) | Encrypted manifest in Git | Yes, encrypted | No | GitOps on one or a few clusters |
| [07-external-secrets](07-external-secrets/) | Vault or a cloud manager, synced to Kubernetes | Only references | Follows the source | Kubernetes with a central secret store |
| [08-aws-secrets-manager](08-aws-secrets-manager/) | AWS | Only Terraform code | Yes, with a rotation function | Workloads on AWS |
| [09-ci-cd-oidc](09-ci-cd-oidc/) | Nothing stored in CI | Only role names | Credentials expire by themselves | Pipelines that reach Vault or a cloud |

## Which one should I use?

1. **Can you avoid the secret?** Prefer workload identity (OIDC, IAM roles, Kubernetes service accounts). A credential that doesn't exist can't leak. See 09.
2. **Only on your laptop?** `.env`, ignored by Git.
3. **Already running Vault or a cloud secret manager?** Use it as the source, and 07 to bring values into Kubernetes.
4. **GitOps, with no secret server?** SOPS, or Sealed Secrets if everything runs on Kubernetes.
5. **Configuring servers with Ansible?** Ansible Vault.
6. **Need per-app, expiring database credentials?** HashiCorp Vault dynamic secrets.

## Getting started

```bash
git init
pip install pre-commit && pre-commit install   # blocks secrets before they are committed

cd 01-dotenv      # needs only Bash, OpenSSL and Python
```

Suggested order: 01, 02, 04, 03, 07, then the rest as you need them.

| Folder | You need |
|---|---|
| 01 | Bash, OpenSSL, Python 3; Docker optional |
| 02 | `ansible-core` |
| 03, 06, 07 | A Kubernetes cluster (kind or minikube is fine), `kubectl`; Helm for 06 and 07; `kubeseal` for 06 |
| 04 | Docker with Compose |
| 05 | `sops`, `age` |
| 08 | Terraform 1.11 or later, an AWS account (Secrets Manager is billed per secret) |
| 09 | A GitHub repo, plus Vault or AWS |

## Guardrails in this repo

- `.gitignore` excludes `.env` files, vault passwords, private keys and Terraform state.
- `scripts/check-encrypted.sh` fails if a file that should be encrypted is plaintext, or if a key, vault password or Terraform state is tracked. Test it with `scripts/test-check-encrypted.sh`.
- [gitleaks](https://github.com/gitleaks/gitleaks) runs before each commit, and in CI over the full history.

## Rules that apply to every method

- **Least privilege.** One identity per app and environment, reading only its own path.
- **Short lifetimes.** Prefer credentials that expire over ones you must remember to rotate.
- **Keep secrets out of** command-line arguments, logs, container images and Terraform state.
- **Encryption moves the problem to the key.** Decide who holds it, where the backup is, and how it is replaced.
- **Rehearse rotation** before you need it: [docs/rotation.md](docs/rotation.md).
- **If one leaks, revoke it first** and clean Git history second: [docs/leak-response.md](docs/leak-response.md).

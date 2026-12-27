# 09 - CI/CD without stored secrets (OIDC)

Long-lived cloud keys in CI settings are a common source of leaks. With OIDC, GitHub signs a short-lived token that says which repo and branch a job runs from. Vault or AWS checks those claims and returns temporary credentials, so nothing needs to be stored in GitHub.

These workflows are examples. To use one, copy it to `.github/workflows/` and replace the `example` values.

## Vault

Run `vault-setup.sh` once as a Vault operator. GitHub's hosted runners must be able to reach your Vault server.

```bash
export VAULT_ADDR=https://vault.example.com
GITHUB_REPO=your-org/your-repo ./vault-setup.sh
```

Then use [vault-oidc.yml](vault-oidc.yml).

## AWS

1. Create an IAM OIDC provider for `https://token.actions.githubusercontent.com`, with audience `sts.amazonaws.com`.
2. Create a role with [aws-trust-policy.json](aws-trust-policy.json), and attach the read policy from [08](../08-aws-secrets-manager/).
3. Use [aws-oidc.yml](aws-oidc.yml).

## What to notice

- **The `sub` claim is the lock.** `repo:your-org/your-repo:ref:refs/heads/main` admits only that branch. A pattern such as `repo:your-org/*` admits every repo in the organisation, and pull request jobs too.
- **Check the format your repo sends.** GitHub lets organisations customise `sub`, and a job that uses a GitHub environment sends `repo:ORG/REPO:environment:NAME` instead.
- **`id-token: write`** lets the job request a token. It gives no write access to the repo.
- **Actions are pinned to a commit**, because a tag can be moved to different code.

## When you do need a stored CI secret

- Scope it to a GitHub environment with required reviewers.
- Never expose it to workflows that run code from forks, and take care with `pull_request_target`.
- Pass it through `env:`. Interpolating `${{ secrets.X }}` directly inside a `run:` script invites shell injection.
- Log masking is a safety net, not protection: an encoded or split value isn't masked.

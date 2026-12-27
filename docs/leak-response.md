# A secret was leaked: what to do

**Revoke first, clean up second.** Assume that a secret pushed to a public repo was copied within minutes. Deleting the commit doesn't undo that.

## 1. Contain

- [ ] Revoke or disable the credential at its source.
- [ ] If revoking it would cause an outage, issue a replacement, deploy it, then revoke. Restrict the old one meanwhile, for example by IP address.
- [ ] For HashiCorp Vault: `vault lease revoke -prefix <path>` for dynamic credentials, `vault token revoke <token>` for tokens.

## 2. Investigate

- [ ] When was it exposed, and who could see it?
- [ ] Check the access logs (Vault audit log, CloudTrail, database logs) from the moment of exposure, not from when it was noticed.
- [ ] Look for anything an attacker may have created to keep access: new users, keys or roles.
- [ ] Find other places where the same value was used.

## 3. Clean up

- [ ] Remove it from the current files.
- [ ] Rewrite history with [git filter-repo](https://github.com/newren/git-filter-repo) if it is worth the disruption. Everyone must clone again, and forks and cached views may keep the old commits.
- [ ] Check CI logs, build artifacts, container image layers and chat.

## 4. Prevent

- [ ] Work out why the pre-commit hook and CI scan missed it, and add a rule if needed.
- [ ] Ask whether the credential could be replaced with a short-lived one.
- [ ] Write down what happened, without blaming anyone and without including the secret.

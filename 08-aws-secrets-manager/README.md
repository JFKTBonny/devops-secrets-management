# 08 - AWS Secrets Manager with Terraform

A managed secret store: IAM controls access, KMS encrypts, and CloudTrail records each read. This example creates one secret and a policy that can read only that secret.

> Applying this creates billable resources: one secret, plus API calls.

## Try it

```bash
terraform init
terraform apply

aws secretsmanager get-secret-value --region eu-south-1 \
  --secret-id "$(terraform output -raw secret_arn)" \
  --query SecretString --output text | python3 -c 'import json,sys; print(sorted(json.load(sys.stdin)))'
# ['DB_PASSWORD', 'DB_USER']  (keys only)

terraform destroy
```

The default region is Milan (`eu-south-1`), which must be enabled in your AWS account first. For another region, add `-var region=eu-west-1` and change the command above.

After `destroy`, AWS keeps the secret for the recovery window (7 days here), and its name can't be reused until then.

## What to notice

- **The password is not in Terraform state.** It comes from an `ephemeral` resource and is passed to a write-only argument, `secret_string_wo`. Older examples use `random_password` with `secret_string`, which stores the value in state in plaintext.
- **Terraform can't see changes to a write-only value.** Raise `secret_version` to generate and store a new password: `terraform apply -var secret_version=2`.
- **The policy names one ARN.** Attach it to the role of the workload that needs it. Avoid `secretsmanager:*` or `Resource: "*"`.

## Rotation

Raising `secret_version` changes only the stored value, not the password in your database. For real rotation, use the managed rotation that RDS and some other AWS services offer, or a rotation Lambda.

## Other clouds

The same design applies to Google Secret Manager and Azure Key Vault: one secret per app and environment, read access for one workload identity, and access logging turned on. ESO supports both.

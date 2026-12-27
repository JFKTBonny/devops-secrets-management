output "secret_arn" {
  description = "ARN of the secret. The value itself is never an output."
  value       = aws_secretsmanager_secret.demo_app.arn
}

output "read_policy_arn" {
  description = "Attach this policy to the workload's IAM role."
  value       = aws_iam_policy.read.arn
}

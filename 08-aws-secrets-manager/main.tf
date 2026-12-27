# Ephemeral: exists only while Terraform runs, and is not written to state or plan files.
ephemeral "random_password" "db" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "demo_app" {
  name                    = "${var.environment}/demo-app/database"
  description             = "Database credentials for demo-app"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "demo_app" {
  secret_id = aws_secretsmanager_secret.demo_app.id

  secret_string_wo = jsonencode({
    DB_USER     = "demo_app"
    DB_PASSWORD = ephemeral.random_password.db.result
  })
  secret_string_wo_version = var.secret_version
}

data "aws_iam_policy_document" "read" {
  statement {
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret",
    ]
    resources = [aws_secretsmanager_secret.demo_app.arn]
  }
}

resource "aws_iam_policy" "read" {
  name        = "${var.environment}-demo-app-read-secret"
  description = "Read the demo-app database secret"
  policy      = data.aws_iam_policy_document.read.json
}

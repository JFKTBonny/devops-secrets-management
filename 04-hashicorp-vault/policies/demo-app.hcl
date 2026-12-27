# KV v2: the API path includes "data/", unlike the vault kv CLI path.
path "secret/data/demo-app/*" {
  capabilities = ["read"]
}

# Request short-lived database credentials.
path "database/creds/demo-app" {
  capabilities = ["read"]
}

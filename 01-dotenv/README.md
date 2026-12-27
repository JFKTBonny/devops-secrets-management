# 01 - .env files

A `.env` file keeps configuration out of code. It does **not** protect the values: it is plaintext on disk. Use it for local development with credentials that work only locally.

## Try it

```bash
../scripts/init-env.sh .        # creates .env with random values, mode 600

set -a; . ./.env; set +a        # export everything in the file
python3 app/check_config.py     # shows which settings are present, never the values
```

With Docker:

```bash
docker compose run --rm app
```

Now remove `API_KEY` from `.env`, open a new shell and run the first version again. The app refuses to start and names the missing setting. Failing at startup is better than failing on the first request.

## What to notice

- `.env.example` is committed and lists every setting. `.env` is ignored.
- The Compose file passes the database password and API key as **files** under `/run/secrets`, not as environment variables. Environment variables show up in `docker inspect`, crash reports and child processes.
- `check_config.py` accepts either `API_KEY` or `API_KEY_FILE`, a convention many official container images use too.

## Limits

No encryption, access control, audit log or rotation. Don't send `.env` files over chat or email. To share values with a team, use [05-sops-age](../05-sops-age/) or a secret manager.

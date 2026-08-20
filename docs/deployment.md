# Backend deployment and recovery

## Runtime

Use Python 3.13, PostgreSQL, and a production WSGI/ASGI server. Example process command:

```sh
gunicorn config.wsgi:application --chdir backend --workers 3 --bind 0.0.0.0:8000 --timeout 30
```

Set `DJANGO_SETTINGS_MODULE=config.settings.production`. Configure `SECRET_KEY`, `DATABASE_URL`, explicit `ALLOWED_HOSTS`, `CORS_ALLOWED_ORIGINS`, `CSRF_TRUSTED_ORIGINS`, Firebase project/service-account secrets, and real provider settings. Never store service-account JSON in Git. Terminate TLS at the platform proxy and forward `X-Forwarded-Proto=https`.

Local filesystem media is development-only. Production must configure a durable Django storage backend/object store for profile, scan, marketplace, and community images. Back up media separately from PostgreSQL.

## Safe deployment order

1. Back up PostgreSQL and durable media.
2. Deploy backward-compatible application/migration code.
3. Run `python manage.py check --deploy` and `python manage.py migrate --noinput` once.
4. Start/restart application workers.
5. Verify `/api/health/`, `/api/health/ready/`, Firebase authentication, and a read-only API.
6. Run destructive data migrations separately after old workers are drained.

## PostgreSQL backup and restore

Create an encrypted, access-controlled backup outside the application host:

```sh
pg_dump --format=custom --no-owner --file=roshan_khet.dump "$DATABASE_URL"
pg_restore --clean --if-exists --no-owner --dbname="$RESTORE_DATABASE_URL" roshan_khet.dump
```

Test restores regularly in an isolated database, run `manage.py migrate`, then verify row counts and critical order/payment/inventory invariants. Define retention and point-in-time recovery with the hosting provider.

## Scheduled work

Run `python manage.py fetch_market_prices` from one trusted scheduler at least every 24 hours. Alert when the newest `MarketPrice.fetched_at` exceeds 24 hours. Provider failures must not delete previously ingested prices.

Configure FCM and payment adapters through environment secrets. Production payment callbacks require provider signature verification. Do not automatically retry non-idempotent payment initiation.

## Load test

Install `backend/requirements-load.txt`, create a dedicated Firebase test user, and export a short-lived ID token only in the load-test process:

```sh
locust -f backend/locustfile.py --host=https://staging.example.com --users 500 --spawn-rate 10 --run-time 15m
```

Run against staging, never production by default. Record workers, database connections/pooling, duration, requests/second, p50/p95/p99, and error rate. The 500-user NFR remains **UNVERIFIED** until this test is executed in a representative environment.

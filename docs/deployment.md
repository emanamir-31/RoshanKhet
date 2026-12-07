# Backend deployment and recovery

For the prepared Neon + Render configuration and the latest remediation status, see **Neon + Render setup** at the end of this document. The dated initial audit below is retained as evidence and is not the current status of every finding.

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

## Go-live audit — 7 December 2026

**Verdict: not ready for an unrestricted public production launch in the current configuration.** A controlled FYP deployment is the next step after closing the deployment/security blockers below. Successful local tests and compilation do not establish hosted end-to-end readiness or field prediction accuracy.

Scope: local source review, full automated test suites, production-settings checks, PostgreSQL migrations/health checks, release compilation, dependency advisory queries, and read-only Firebase project checks. No hosted environment was supplied or deployed. No live payment, push message, data reset, credential revocation, or Git history rewrite was performed. Checks ran on Windows with Python 3.12.10; the target Linux hosting image remains unverified.

### Blocking deployment and security findings

| Priority | Finding and evidence | Required closure |
|---|---|---|
| High | Effective production settings still use the known `unsafe-development-only-...` Django secret fallback. `DEBUG=False` is effective, but the secret is not production-safe. | Supply a unique random server secret and reject the development fallback when loading production settings. |
| High | `CORS_ALLOW_ALL_ORIGINS=True` remains effective under production settings; allowed hosts include local/tunnel hosts and no deployment domain. The base setting is evaluated before production overrides `DEBUG`. | Restrict CORS to the actual HTTPS frontend origins and set explicit production hosts and CSRF origins. Review TLS proxy configuration on the chosen platform. |
| High | A Firebase service-account private key remains in reachable Git history at `d90524c4`. The current local key has a different key ID. The Google IAM key-list request returned 403, so revocation of the historical key could not be verified. | Have an account with IAM key-management access confirm the historical key is deleted/disabled. If it is active, revoke it. Follow `authentication-security-closure.md`; removing a file or rewriting history alone does not revoke a key. |
| High | `STATIC_ROOT` is absent. Production `collectstatic --dry-run --noinput` fails with `ImproperlyConfigured`; Django's production test client returns 404 for `/static/admin/css/base.css`. | Configure static collection and an actual serving path through the platform/proxy or a supported static middleware/storage setup. |
| High | Uploads use `FileSystemStorage` under `backend/media`; media URLs are served by Django only when `DEBUG=True`. No durable object-store configuration is implemented. | Configure a persistent volume plus production media serving, or implement/configure object storage. Test uploads and downloads after a redeploy. Back up media separately. |
| High | The effective database is local PostgreSQL, and its application connection uses a PostgreSQL superuser role. | Provision the hosted database with a restricted application role, appropriate TLS/network settings, backups, and a tested restore. Run migrations on the hosted database. |
| High, requires triage | `npm audit --omit=dev` reports 7 affected package entries: 1 critical and 6 high, including transitive `websocket-driver`, `@grpc/grpc-js`, `follow-redirects`, and `re2js`; some Firebase entries inherit transitive findings. | Determine reachability in the browser output, update supported affected dependencies, then rebuild/retest/re-audit. These counts do not demonstrate that every issue is exploitable in this browser app. Do not blindly apply the suggested forced Firebase downgrade. |
| Android release blocker | `flutter build apk --release --no-pub` failed in Java compilation: `GeneratedPluginRegistrant.java` references missing `dev.flutter.plugins.integration_test.IntegrationTestPlugin`. | Resolve the generated plugin/dependency mismatch and make a clean release build pass. A previously successful debug build does not close this release failure. |
| Deployment configuration | Flutter defaults to localhost on web and `10.0.2.2` on Android. Admin web defaults to `/api` outside localhost. Firebase currently authorizes only localhost and the project's Firebase Hosting domains. | Build Flutter with the real HTTPS `API_BASE_URL`; set admin `VITE_API_BASE_URL` or an intentional same-origin API proxy. Add any chosen new frontend domain to Firebase authorized domains. |
| Release packaging | Inventory screens/services and the dashboard shortcut have local changes, including untracked new files. | Include the reviewed changes in the release commit before a Git-based deployment. Never add local secrets, environments, logs, or uploaded media. |

### Product and reliability limitations

- **Disease predictions:** the current model is `mobilenetv3-c2de49a91d8e`; its artifacts are tracked and the model loads successfully. The supplied 1,374-image result file reports 87.41% argmax accuracy but is explicitly non-independent. The recorded 15-photo internet sample has 4/15 correct raw predictions (26.7%); the upload-aware workflow accepted two correct and two incorrect diagnoses. Export-parity checks reproduce these predictions and do not support blaming TFLite conversion. This selected sample is not a population accuracy estimate, but it prevents claiming reliable field prediction. See `disease-internet-test-2026-12-06.md`, `disease-export-parity-2026-12-06.md`, and `disease-validation-report.md`. Further independent evaluation/model improvement is needed for a reliable public prediction claim; an FYP demonstration must describe the limitation.
- **Gemini wheat verification:** provider and key are configured locally. This audit did not submit an image or establish hosted quota/egress availability. A hosted authenticated scan must demonstrate wheat verification, inference, uncertain results, and failure handling.
- **Payments:** Easypaisa and PayFast intentionally report unavailable. No verified live adapters or merchant onboarding exist. Production mock settlement is blocked. A deployment can offer COD only until gateway onboarding/integration/testing is completed; it cannot advertise working online payments.
- **Notifications:** real FCM sending and Android handling exist. There are zero active device tokens in the local database. The current Firebase credential successfully retrieved Firebase project configuration, but this does not prove FCM delivery permission or device delivery. Test a registered phone in foreground, background, and after cold launch. iOS APNs and web VAPID/service-worker setup remain incomplete.
- **Notification latency:** `transaction.on_commit` runs the FCM submission synchronously in the request process. A durable retry queue is absent. Slow FCM calls can delay an order/payment response even after its transaction commits. Measure response timing and introduce bounded/background delivery for production reliability.
- **Startup:** `main.dart` awaits Firebase and push setup before `runApp`; there is no rendered startup error/retry screen for an initialization exception. Test fresh-browser/device startup and denied permissions. A release build compiling successfully does not cover this path at runtime.
- **Mandi rates:** the local latest observation is 6 December 2026, and the last successful AMIS sync is 6 December 2026 at 05:41 UTC. Daily ingestion code exists; a hosted scheduler was not verified. Schedule one daily sync and monitor freshness/failures.
- **Scaling/operations:** throttling and weather cache currently use process-local memory. Shared caching/rate limits, production monitoring/alerts, backup restore, and representative load testing have not been verified. Do not claim support for 100/500 concurrent users from unit tests.
- **Authorization consistency:** inventory's main queryset grants global scope only to `ADMIN`, although permissions also admit `SUPER_ADMIN`. Order transitions similarly grant the administrator override only to `ADMIN`. This can deny intended super-admin operations; add role-specific coverage and align the behavior before promising complete admin parity. Anonymous probes of inventory, dashboard overview, and admin-user endpoints correctly returned 401.
- **Android distribution:** the release build configuration uses the debug signing key. Configure proper release signing for a public app-store release. A local/demo APK is a separate distribution case.
- **Remaining interface gaps:** privacy-policy/terms links are disabled; dark mode and live chat are marked unavailable/coming soon. Do not describe these features as complete.
- **Reproducibility:** Python runtime dependency ranges are not an exact production lock. Validate a clean installation and model inference on the target Linux image, not only this existing Windows environment.

### Verification results

| Check | Result |
|---|---|
| Full backend suite, real PostgreSQL test database | **282 passed, 2 failed**, 27 warnings |
| Full Flutter suite | **90 passed** |
| React admin suite | **12 passed** across 2 files |
| React production build | Passed; approximately 595 kB main JS chunk, with a bundle-size warning |
| Flutter release web build | Passed; compiled with local/default API configuration, requiring a production-URL rebuild |
| Android release APK build | **Failed:** generated registrant references a missing `integration_test` plugin class |
| Django migration drift | No changes detected |
| Local database migration plan | All listed migrations applied |
| Production-settings Django checks | 18 OpenAPI/schema warnings; these do not detect the known secret fallback |
| Static collection dry-run | **Failed: missing STATIC_ROOT** |
| Full Flutter static analysis | 95 informational findings; no analyzer errors or warnings |
| Admin lint | 89 warnings; no reported errors |
| Installed Python dependency consistency | `pip check`: no broken requirements |
| OSV Python advisory query | 193 installed distributions checked; no known advisories returned at audit time |
| npm production dependency advisory query | 7 affected package entries: 1 critical, 6 high; browser reachability requires triage |
| Production-settings in-process health/readiness probes | Both returned 200 against the local database; no hosted/TLS probe performed |

The failing backend tests are `test_successful_payment_has_safe_receipt_and_inventory_storage_metadata` and `test_concurrent_payment_initiation_allows_one_success`. Both call development mock payment initiation without opting into the explicit development-payment settings fixture, so `PaymentGatewayUnavailable` is raised. Update the test setup and rerun the complete suite; do not weaken the production payment guard to make these tests pass.

Raw local evidence is retained in `backend/audit-backend-tests.log`, `backend/audit-static-collection.log`, `backend/logs/audit-python-dependencies.json`, `backend/logs/audit-firebase-security.json`, `backend/logs/audit-npm.json`, and the ignored `mobile/audit-*.log` (including `audit-android-release.log`) and `admin-web/audit-admin-lint.log` files. These local artifacts are not deployment inputs.

### Release acceptance order

1. Close the secret/key, origin restrictions, dependency-triage, static/media, and restricted hosted-database findings.
2. Configure the chosen HTTPS services, Firebase domains, provider secrets, persistent storage, daily mandi scheduler, and release build URLs. Keep online payments unavailable unless actually integrated.
3. Make the full backend suite pass with the intended mock-test setup, resolve the Android release compilation failure, then validate a clean Linux server installation and collectstatic/migrations.
4. Deploy a restricted staging/FYP environment and test fresh signup/login/reset, both user roles, inventory, listings/orders/COD, uploads after redeploy, Gemini/model scan behavior, and real-device notifications through the hosted URLs.
5. Verify backup restore, monitoring, performance, and the release commit/build before allowing a broader public launch. Reliable field disease prediction remains a separate model-quality requirement.

## Neon + Render setup

The repository now contains a schema-validated `render.yaml` for a Python backend, a React admin static site, and the Flutter web static site. It uses an external Neon database and external S3-compatible media storage. Applying this file is a deployment action; no services or accounts have been created by preparing it. The included backend plan is `free` for FYP evaluation, with no paid database/disk/cron resource automatically provisioned.

### Changes completed after the initial audit

- Production settings reject the known default/placeholder Django secret, force unrestricted CORS off, require explicit HTTPS frontend origins, and reject disabled TLS on remote database connections. A unique secret was generated only in the ignored local `.env`; the hosted service needs its own secret.
- WhiteNoise serves compressed/hashed collected static files. `STATIC_ROOT` and `MEDIA_ROOT` are configurable. Static collection succeeded, and an HTTPS production-settings request for Django admin CSS returned 200.
- S3-compatible storage is configurable through `STORAGES`, with private signed URLs and non-overwriting uploads. This is configuration support, not proof that a bucket/account exists or has been tested.
- Neon-compatible connection settings use TLS, short-lived connections, and disabled server-side cursors for transaction pooling.
- The two legacy mock-payment tests explicitly opt into development settings; production mock settlement remains blocked. Super-admin inventory scope/order transitions are aligned with admin behavior and covered by tests.
- Health/readiness probes bypass user rate limits and HTTPS redirects so Render can check readiness internally. Other endpoints retain the HTTPS redirect and access controls.
- App startup renders before asking for notification permission. Initialization failures now show a retry screen instead of leaving an unhandled blank page; push setup remains best-effort. Web push is still not configured.
- Axios and vulnerable transitive dependencies were updated. The final full npm audit reports zero known vulnerabilities. Render's admin build uses Node 24.12.0, matching the declared minimum version; update local Node as well.
- The Android test-plugin registration error was cleared by regenerating plugins through the normal Flutter release command. The next attempt exposed a separate Gradle metaspace limit; that limit was raised while retaining a small heap and a single build worker. Do not run Flutter build/test/analyze processes concurrently in the same checkout, because generated registrants can be overwritten by a different build mode. See the final verification note for the resulting release-build status.

### Account configuration and deployment order

1. **Neon:** create the application database and a restricted application login that owns only the required application schema/tables. Copy the connection URL into Render's secret `DATABASE_URL`; preserve Neon TLS parameters. A pooled runtime URL is supported. Keep backups/restore capability and test migrations against a staging branch before a public release. Do not reuse the local PostgreSQL superuser credentials.
2. **Durable uploads:** create an S3-compatible bucket and credentials restricted to that bucket. Keep the bucket private; configure bucket CORS for GET/HEAD from the actual web/admin origins as needed by browser image rendering. Set `STORAGE_BACKEND=storages.backends.s3.S3Storage` plus the `S3_*` fields from the storage provider. For AWS, endpoint/region may use SDK defaults; compatible services normally provide their own endpoint/region. Neon stores database rows; it does not automatically preserve files uploaded to Render's disk.
3. **Render backend:** use root directory `backend`, build command `bash scripts/render-build.sh`, start command `bash scripts/render-start.sh`, and health path `/api/health/ready/`. Use `backend/.env.production.example` as the environment checklist. Set a unique `DJANGO_SECRET_KEY` of at least 50 random characters, the Neon URL, Firebase service-account JSON, Gemini key, and storage credentials directly in Render's environment/secret controls. A local generation command is `python -c "import secrets; print(secrets.token_urlsafe(64))"`; enter its output in Render, not Git or chat. The Render-assigned hostname is added automatically to Django's allowed hosts. Add custom hostnames explicitly.
4. **Migrations:** set the pooled Neon connection as `DATABASE_URL` and the direct/non-pooled connection as `MIGRATION_DATABASE_URL`. The single-instance FYP configuration sets `RUN_MIGRATIONS_ON_START=true`, applying migrations with the direct URL before Gunicorn starts with the pooled runtime URL. If no migration URL is supplied, it falls back to `DATABASE_URL`. For a paid/multi-instance rollout, run migrations once with the direct connection in Render's pre-deploy command and set the startup flag false. The build step collects static files and checks production configuration; it does not seed demo users or overwrite application data.
5. **Render websites:** admin root `admin-web`, build `npm ci && npm run build`, publish `dist`; set `NODE_VERSION=24.12.0` and `VITE_API_BASE_URL=https://YOUR_BACKEND/api`. Farmer/buyer web root `mobile`, build `bash scripts/render-build.sh`, publish `build/web`; set `API_BASE_URL=https://YOUR_BACKEND/api/`. The Flutter script installs a pinned official Flutter SDK and rejects a missing/non-HTTPS API URL. The blueprint includes SPA rewrites. Service URLs are assigned by Render, so configure/redeploy the websites once the actual backend URL is known.
6. **Cross-origin login:** after the website URLs are assigned, set the backend's `CORS_ALLOWED_ORIGINS` and `CSRF_TRUSTED_ORIGINS` to those exact HTTPS origins, comma-separated, and redeploy it. Add the website hostnames (without `https://`) under Firebase Authentication's authorized domains. Do not copy the local tunnel wildcard into production.
7. **Mobile build:** once the backend works over HTTPS, run `flutter build apk --release --dart-define=API_BASE_URL=https://YOUR_BACKEND/api/` from `mobile`. Normal Flutter dependency/plugin generation is intentional. Set up a real release keystore and Firebase SHA fingerprints before public app-store distribution; current fallback signing remains the debug key for local/demo builds. Keystores and `android/key.properties` are ignored by Git.
8. **Mandi scheduler:** configure one trusted scheduler to run `python manage.py sync_mandi_prices` at `0 3 * * *` UTC (08:00 Pakistan time), with the hosted environment. Run the existing backfill command once if historical prices are needed. Cron jobs are a separate Render service and are not included/provisioned by this blueprint; check costs or use another trusted scheduler. Monitor successful-sync freshness.
9. **Close the historical-key finding:** in Google Cloud IAM/service accounts, confirm that the key historically committed at `d90524c4` is disabled/deleted. The currently configured key differs, but the read-only audit account could not list historical keys (403). No key was revoked automatically. Follow `authentication-security-closure.md`.
10. **Verify the hosted system:** check health/readiness, fresh login/reset/onboarding, both user roles and admin permissions, inventory stock/history, listings/orders/COD, persistent uploads after redeploy, a Gemini-validated scan and uncertain/unavailable cases, and real-phone notifications after token registration. Exercise backup restore and measure representative load before opening access broadly.

Render's free backend sleeps after 15 idle minutes and can take about a minute to wake; free local files are lost on restart/redeploy. This can exceed the app's normal API timeout. Use it for controlled FYP evaluation with an explicit warm-up, or choose an appropriate always-on paid service for dependable public availability. See [Render free-service limits](https://render.com/docs/free), [Render Django deployment](https://render.com/docs/deploy-django), [Blueprint fields](https://render.com/docs/blueprint-spec), [Neon Django connections](https://neon.com/docs/guides/django), and [S3 storage configuration](https://django-storages.readthedocs.io/en/latest/backends/amazon-S3.html).

Online payments, measured field model accuracy, verified real-device FCM delivery, historical-key revocation, a configured bucket, backup restore, and hosted load tests still require the separate work described above. Preparing deployment files does not complete these checks.

### Daily mandi scheduler activation

`.github/workflows/mandi-sync.yml` prepares a daily AMIS refresh at `0 3 * * *` UTC (08:00 Asia/Karachi), with a manual-run trigger and overlap prevention. It runs separately from the Render web process, so Render sleeping/restarting does not remove the schedule. GitHub schedules can be delayed; this is a daily refresh, not a guaranteed exact-time feed. Workflow usage is subject to the repository's GitHub Actions allowance/billing.

After the backend migrations have succeeded, push this workflow to the default branch. In GitHub **Settings → Secrets and variables → Actions**, add repository secrets `MANDI_DATABASE_URL` (the direct Neon application connection) and `FIREBASE_CREDENTIALS_JSON` (the server-only credential for existing price-watch pushes). Add repository variable `ENABLE_MANDI_SCHEDULER=true`. Until that variable is enabled, scheduled/manual jobs are skipped. Start **Actions → Daily mandi price sync → Run workflow** once and verify its logs and the hosted price data before relying on the schedule. Source errors cause a failed run rather than silent workflow success. Never configure a second scheduler for the same ingestion at the same time.

Weather currently refreshes through API requests; order/payment/inventory notifications are event-driven. Automated database backups/restore checks depend on the selected Neon recovery plan and a separate tested backup process; this workflow does not implement those or scheduled weather push notifications.

### Remediation verification results

- Full PostgreSQL-backed backend rerun: **290 passed**. The subsequently added health-probe test and updated production configuration cases passed in a separate **6-test** targeted run; the current tree contains 291 backend tests.
- Full Flutter suite: **90 passed**. Final startup-file analysis: no issues found.
- Updated Flutter release web compilation: **passed** after the startup changes. The local build still uses default API configuration; Render's build script requires the real HTTPS API URL.
- Clean `npm ci`, admin production build, and **12 admin tests passed on Node 24.12.0**, matching Render configuration. Full npm audit: **zero known vulnerabilities**, including development dependencies. A main-bundle size warning remains.
- OSV query after installing static/storage dependencies: **199 installed Python distributions checked, no known advisories returned**. `pip check` reports no broken requirements.
- Android release compilation: **passed**, producing `mobile/build/app/outputs/flutter-apk/app-release.apk` (approximately 57 MB). This compilation used the default development API address and debug-key signing; rebuild with the hosted URL and appropriate signing before distribution.
- Render Blueprint validates against the published JSON schema. The three shell entry points pass Bash syntax checks; the official Flutter 3.44.8 tag matches the pinned SDK revision. Actual Linux/Render execution and S3 uploads still need account configuration and hosted verification.
- Production static collection and an admin CSS response were verified locally with explicit test origins; this does not verify a hosted TLS proxy or storage bucket.

The first remediation test run overlapped two processes against the same disposable PostgreSQL test database and was discarded. The complete successful backend rerun was serial; the production payment guard was not relaxed.

# Roshan Khet Backend

Django REST Framework foundation for the Roshan Khet mobile and administration clients. Firebase Authentication is the only client authentication provider; send `Authorization: Bearer <Firebase ID Token>` to protected endpoints.

## Setup

1. Create a virtual environment and install `requirements.txt`.
2. Copy `.env.example` to `.env` and configure PostgreSQL.
3. Run `python manage.py migrate` and `python manage.py seed_initial_data`.
4. Start with `python manage.py runserver`.

Development, production, and backend tests use PostgreSQL through `DATABASE_URL`. There is no SQLite fallback; database connection failures are reported directly. Swagger is available at `/api/docs/`.

### Firebase Auth Emulator integration smoke

Run the Auth Emulator locally with Firebase project `demo-roshankhet` on `127.0.0.1:9099`. Set `ROSHAN_POSTGRES_TEST_URL` to a PostgreSQL URL for a dedicated, non-superuser test role that has `CREATEDB` but not `CREATEROLE`, and connects to the `postgres` maintenance database. The smoke script creates a uniquely named `roshan_khet_auth_smoke_<random>` database, applies migrations, runs the checks, and drops only that generated database on exit. Do not use an application or production credential for this role.

```powershell
$env:ROSHAN_POSTGRES_TEST_URL = 'postgresql://<test-role>:<secret>@127.0.0.1:5432/postgres'
python scripts/firebase_auth_emulator_smoke.py
Remove-Item Env:ROSHAN_POSTGRES_TEST_URL
```

The smoke script refuses missing/non-PostgreSQL URLs, the wrong maintenance database, and privileged roles. Firebase emulator checks require the emulator to be running separately; the script never falls back to SQLite.

The disease predictor uses the bundled TFLite model, mandi prices use AMIS ingestion, and push notifications use Firebase Cloud Messaging. Weather supports the live Open-Meteo provider described below.

## Weather provider

Set `WEATHER_PROVIDER=open_meteo` to use Open-Meteo's forecast API from the Django backend. Its free non-commercial endpoint needs no API key. `OPEN_METEO_BASE_URL` supports a future alternate customer endpoint; request timeout, limited retries, forecast length, current/forecast cache TTLs, and agricultural advisory thresholds are configured with the `WEATHER_*` variables in `.env.example`. The explicit `mock` provider is development/test-only and is rejected by production settings.

Clients must display the returned attribution (`Weather data: Open-Meteo`). `/api/weather/current/`, `/api/weather/forecast/`, and `/api/weather/alerts/` accept a user-owned `farm` UUID, a validated `latitude`/`longitude` pair, or otherwise use the authenticated user's coordinates. Forecast and alert requests accept `days=1..14`. Alert results are forecast-derived agricultural advisories only; they are not Pakistan Meteorological Department or other official government warnings.

## AMIS mandi prices

Mandi rates use the Punjab Agriculture Market Information Service (AMIS) Wheat feed at `http://www.amis.pk/ViewPrices.aspx?commodityId=1&searchType=0`.

The production data path is `AMIS -> scheduled Django ingestion -> PostgreSQL -> REST API -> Flutter`. The product retains a rolling 60-day history only. Use `python manage.py backfill_mandi_prices` once to populate that window. Normal operation uses `python manage.py sync_mandi_prices`, which refreshes the 60-day window for late AMIS publications and removes older AMIS observations. Failed or empty scrapes never replace valid prices with fake values.

For active markets without any rate in that window, run `python manage.py scrape_missing_mandi_prices --lookback-days 1000`. It scrapes backward by normalized market name and stores only one genuine last-known AMIS fallback per unresolved market; it never manufactures or copies another city's rate.

Schedule the command daily at 08:00 Asia/Karachi. On a server configured for Pakistan time:

```cron
0 8 * * * cd /path/to/backend && /path/to/venv/bin/python manage.py sync_mandi_prices
```

On a UTC scheduler, use `0 3 * * *` (08:00 Pakistan Standard Time is 03:00 UTC). The API endpoint used by Flutter is `GET /api/market-prices/current/`; API requests read PostgreSQL and never scrape AMIS live.

## P1 development providers

- Disease uploads pass Pillow file/decode validation and a pixel-detail quality gate, then run the bundled 15-class MobileNetV3Large TFLite model in production. Class-specific confidence thresholds return accepted or uncertain/top-three results. Development can explicitly select the deterministic mock provider for isolated tests.
- `python manage.py fetch_market_prices` remains as a backward-compatible alias for the AMIS ingestion command. No demo mandi provider is selected at runtime.

## P2 marketplace and payments

- New farmer listings always enter `PENDING_APPROVAL`; only administrators can approve/reject them. Material edits and new images return active listings to approval.
- Order creation locks the listing row and reserves quantity immediately. Cancellation restores the reservation once; zero availability marks a listing `SOLD`.
- Payments use a deterministic development-only mock provider. `test_scenario` may be `SUCCESS` or `FAILED` while `PAYMENT_PROVIDER=mock`. Amounts are always derived from the order, multiple failed attempts are retained, and at most one successful payment is allowed per order.
- A real provider still requires credentials, signed callback verification, and a provider-specific adapter.

## P3 notifications and inventory

- Database notifications are persisted before best-effort FCM submission, which runs after the surrounding transaction commits. A push failure never removes the inbox notification or rolls back the business transaction. Submission is synchronous after commit; a durable background retry queue is not implemented.
- Users can manage category preferences and register/deactivate their own Android, iOS, or web device tokens. Tokens are never exposed through list APIs.
- Order placement, fulfillment transitions, cancellations, and payment outcomes create scoped transactional notifications through `NotificationService`.
- Inventory quantity is read-only through normal item updates. Stock changes use explicit actions, lock the item row, create an immutable before/after transaction record, and reject negative results.
- Low-stock notifications fire once when an item enters the low-stock condition, reset after replenishment, and can fire again on a later threshold crossing.

### Firebase push setup and verification

Set `PUSH_PROVIDER=fcm` and use the existing `FIREBASE_CREDENTIALS_PATH` or `FIREBASE_CREDENTIALS_JSON` on the backend. Credentials, `FIREBASE_PROJECT_ID`, and the mobile Firebase configuration must belong to the same project, with Firebase Cloud Messaging API v1 enabled and messaging permission granted to the service account. Keep service-account keys on the backend only. Restart the server after changing environment variables.

On Android, rebuild the app using a backend URL reachable from the phone, sign in, and allow notification permission. For example, `flutter build apk --debug --dart-define=API_BASE_URL=https://YOUR-BACKEND/api/` from `mobile/`. The default Android API URL is for an emulator and will not reach your computer from another physical phone.

An order placed by another test account should notify its seller. Check foreground display, a background tray notification, and tapping a notification after the app was closed. Taps open the authenticated notification inbox after session restoration. Preference switches control push delivery; inbox records remain available. FCM acceptance alone is not proof of phone delivery. Force-stopped apps and denied notification permission can prevent display.

The sender supports multiple devices, batches up to 500 tokens, and disables tokens only when FCM reports them unregistered. It never sends in Firebase Auth Emulator/demo-project mode. `mock` remains an explicit local/test option gated by `ALLOW_MOCK_PROVIDERS`. Android uses the `roshan_khet_updates` channel; foreground messages show an in-app banner with a View action. iOS still requires APNs credentials/capabilities and physical-device verification; web push requires a service worker/VAPID setup and is not configured here.


## Mobile device weather

The dashboard resolves one-shot device location first, then a selected farm (or the sole farm), then saved profile coordinates. Multiple farms require an explicit weather-card selection; that choice lasts for the dashboard session. No city coordinates are invented. Farm/profile fallbacks require stored coordinates.

Flutter uses the shared Firebase-authenticated API client with `lat` and `lon` on `/api/weather/current/`, `/api/weather/forecast/?days=7`, and `/api/weather/alerts/?days=7`. Legacy `latitude`/`longitude` and owned `farm` requests remain supported. Incomplete, nonfinite, mixed aliases and out-of-range pairs return HTTP 400. Existing unit-labelled response fields remain unchanged; current weather now also includes `is_day`.

Current cache keys are `weather:v2:<provider>:current:<latitude to 4 decimals>:<longitude to 4 decimals>`; forecast keys use `forecast` and append forecast days. Default TTLs are 600 and 900 seconds respectively. Existing environment overrides still apply. A manual refresh reacquires location and calls Django, which can reuse a valid location-specific cache entry. Provider failures are not cached.

The dashboard loads initially, on manual/pull refresh, and rechecks location on resume or return to Home. Automatic checks fetch weather when 10 minutes old, after a failure, when the source changes, or after at least 750 metres of movement. There is no location stream or background tracking. Device permission errors, disabled services, timeout, fallback source and API failures are visible in the existing card. Observation time and client update time are shown separately.

`WEATHER_PROVIDER` now defaults to `open_meteo`; remove any existing `mock` override or set `WEATHER_PROVIDER=open_meteo` and restart Django. No API key is needed. Rebuild the mobile app for the added Android/iOS foreground location permissions. Physical devices need a reachable `API_BASE_URL`; web geolocation requires a secure browser context (HTTPS or localhost). Native device permission/resume behavior and live end-to-end weather still need real-device verification.

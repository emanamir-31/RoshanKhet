# Roshan Khet Backend

Django REST Framework foundation for the Roshan Khet mobile and administration clients. Firebase Authentication is the only client authentication provider; send `Authorization: Bearer <Firebase ID Token>` to protected endpoints.

## Setup

1. Create a virtual environment and install `requirements.txt`.
2. Copy `.env.example` to `.env` and configure PostgreSQL.
3. Run `python manage.py migrate` and `python manage.py seed_initial_data`.
4. Start with `python manage.py runserver`.

For an explicitly opted-in local/test fallback, set `USE_SQLITE=True`; production settings always use PostgreSQL. Swagger is available at `/api/docs/`.

The disease predictor, market source, and FCM sender are adapter placeholders. Weather supports the live Open-Meteo provider described below.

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

- Disease uploads pass real Pillow file/decode validation, then a deterministic mock quality/crop screening provider and deterministic `mock-dev-v1` disease classifier. Filename markers `blurry`, `nonplant`, `notwheat`, and `lowconfidence` exercise rejected-analysis paths in development. No MobileNetV3 model is loaded.
- `python manage.py fetch_market_prices` remains as a backward-compatible alias for the AMIS ingestion command. No demo mandi provider is selected at runtime.

## P2 marketplace and payments

- New farmer listings always enter `PENDING_APPROVAL`; only administrators can approve/reject them. Material edits and new images return active listings to approval.
- Order creation locks the listing row and reserves quantity immediately. Cancellation restores the reservation once; zero availability marks a listing `SOLD`.
- Payments use a deterministic development-only mock provider. `test_scenario` may be `SUCCESS` or `FAILED` while `PAYMENT_PROVIDER=mock`. Amounts are always derived from the order, multiple failed attempts are retained, and at most one successful payment is allowed per order.
- A real provider still requires credentials, signed callback verification, and a provider-specific adapter.

## P3 notifications and inventory

- Database notifications are always persisted before best-effort push delivery. The default push provider is deterministic and local-only; Firebase/FCM is not configured.
- Users can manage category preferences and register/deactivate their own Android, iOS, or web device tokens. Tokens are never exposed through list APIs.
- Order placement, fulfillment transitions, cancellations, and payment outcomes create scoped transactional notifications through `NotificationService`.
- Inventory quantity is read-only through normal item updates. Stock changes use explicit actions, lock the item row, create an immutable before/after transaction record, and reject negative results.
- Low-stock notifications fire once when an item enters the low-stock condition, reset after replenishment, and can fire again on a later threshold crossing.

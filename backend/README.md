# Roshan Khet Backend

Django REST Framework foundation for the Roshan Khet mobile and administration clients. Firebase Authentication is the only client authentication provider; send `Authorization: Bearer <Firebase ID Token>` to protected endpoints.

## Setup

1. Create a virtual environment and install `requirements.txt`.
2. Copy `.env.example` to `.env` and configure PostgreSQL.
3. Run `python manage.py migrate` and `python manage.py seed_initial_data`.
4. Start with `python manage.py runserver`.

For an explicitly opted-in local/test fallback, set `USE_SQLITE=True`; production settings always use PostgreSQL. Swagger is available at `/api/docs/`.

The disease predictor, weather provider, market source, and FCM sender are adapter placeholders. They do not provide live or production behavior until their respective implementations and credentials are supplied.

## P1 development providers

- Disease uploads pass real Pillow file/decode validation, then a deterministic mock quality/crop screening provider and deterministic `mock-dev-v1` disease classifier. Filename markers `blurry`, `nonplant`, `notwheat`, and `lowconfidence` exercise rejected-analysis paths in development. No MobileNetV3 model is loaded.
- `python manage.py fetch_market_prices` uses three deterministic demo mandi records and persists them through the same normalizer, market resolution, and PostgreSQL upsert pipeline intended for a future government provider. Repeated runs update rather than duplicate the records.
- Production deployment should invoke `python manage.py fetch_market_prices` from a trusted scheduler at least once every 24 hours after replacing/configuring the provider. API requests never trigger ingestion.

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

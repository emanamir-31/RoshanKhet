# RoshanKhet API data-flow audit

## Shared authentication

Flutter calls the singleton `ApiClient`, whose Dio request interceptor obtains the current Firebase user's ID token and sends `Authorization: Bearer <token>`. React authenticates with the Firebase Client SDK, exchanges the token through `/api/accounts/firebase-auth/`, and its shared Axios interceptor now obtains the current user's token before protected requests. A single forced-refresh retry is attempted after a 401. Django's `FirebaseAuthentication` verifies the Firebase ID token, resolves `firebase_uid` to the local `accounts.User`, rejects suspended users, and exposes that PostgreSQL user to DRF permissions.

No Django JWT or SimpleJWT path is used. Direct backend tests use DRF `force_authenticate`; they test handlers and persistence but are not Firebase end-to-end tests.

## Feature traces

### Authentication and profile

Flutter Firebase login/signup/Google auth calls `/api/accounts/onboard/` when required and `/api/accounts/me/` for local role/profile state. Profile PATCH uses `UserSerializer`; protected `role` and `is_active` fields are read-only. React Firebase login calls `/api/accounts/firebase-auth/`, then uses the shared bearer client. Firebase credential, token expiry/revocation, and deployed-project behavior require live verification.

### Farms and crops

Flutter Farm service lists and creates owned farms through `/api/farms/`. DRF viewsets use UUID `public_id` lookups and owner-filtered querysets. The React API exports farm/crop CRUD helpers, but its current pages only use list calls; unused helpers are classified `UNUSED`, not connected UI flows.

### Marketplace

Flutter listing creation posts serializer field names exactly and uploads images to the listing `images` action using multipart form data. Listings persist with pending moderation state. React pending-listing approve/reject/delist actions map to admin endpoints and refresh page data. Buyer listing reads consume DRF pagination through `results`.

### Cart, orders, and payments

Checkout posts listing UUID, quantity, delivery address, and phone to `/api/orders/`. The backend serializer calls transactional order placement, calculates stored price totals, and reserves stock. Cancellation uses the order action. Online checkout then calls `/api/payments/initiate/`; transaction persistence is connected, while the configured payment provider defaults to `mock`, so the provider leg remains `PARTIAL`.

### Inventory

Flutter list/create calls match `InventorySerializer`, including `initial_quantity`. React list/create/update/delete calls match the inventory viewset. Backend services create immutable transactions and prevent invalid stock changes. Live concurrent PostgreSQL locking behavior remains a live integration concern; PostgreSQL-marked tests are skipped when that database is unavailable.

### Mandi prices

Flutter uses `/api/market-prices/latest/`, `/market-history/`, commodities, markets, and PriceWatch creation. AMIS ingestion writes market prices to PostgreSQL. `/`, `/current/`, and `/latest/` are intentional compatibility aliases for current price data. Actual AMIS network ingestion was not executed in this audit.

### Weather

Flutter resolves coordinates with Geolocator/farm/manual fallback, then calls `/api/weather/current/`, `/forecast/`, and `/alerts/`. Django validates `lat`, `lon`, and `days`, invokes the configured Open-Meteo provider, caches responses, and returns mapped objects consumed by `WeatherController` and visible WeatherCard states. Mocked contract tests pass; live device location and Open-Meteo calls remain pending.

### Notifications

Database notification list, detail/mark-read, mark-all-read, preferences, and broadcast paths are connected. Device-token registration endpoints exist. Server-side push delivery defaults to a mock/incomplete provider, so FCM delivery remains `PARTIAL`.

### Community

Flutter post, comment, like, and unlike calls match DRF actions and update visible state. The React admin comment collection previously had no GET collection handler; `ListModelMixin` now exposes the route and an authenticated database test proves its paginated response.

### Feedback, reports, and ratings

Flutter feedback submission persists through `/api/feedback/`. React report/feedback moderation calls map to admin handlers. Ratings endpoints exist, but the exported React ratings helper has no current page caller and is `UNUSED`.

### Disease detection

Flutter now loads owned crops, uploads the selected image to the existing multipart analyze endpoint, renders accepted or uncertain model responses, shows top-three alternatives for uncertain decisions, and loads paginated history from Django. The backend validates crop ownership and image content, runs the bundled 15-class MobileNetV3Large model through a cached thread-safe LiteRT interpreter, applies class-specific validation thresholds, persists the scan/decision metadata, and returns the stored record. The model artifact was executed in automated tests; live camera/gallery images still require device verification.

### Administration

React dashboard, users, marketplace, orders, payments, inventory, mandi, community, communications, moderation, audit logs, and settings calls use the shared Axios client. Mutation pages refresh after success. User activation/suspension now accepts the intended ADMIN role and keeps self/super-admin protections. Admin creation/removal remains super-admin-only.

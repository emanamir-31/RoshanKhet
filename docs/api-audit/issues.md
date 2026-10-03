# API audit issues

## Fixed

| Issue | Effect | Fix |
|---|---|---|
| React production API base used `http://127.0.0.1:8000/api` | A deployed browser called its own computer instead of the deployed API | Use `VITE_API_BASE_URL`; fall back to localhost only during localhost development and same-origin `/api` elsewhere |
| React stored one Firebase ID token indefinitely | Expired tokens caused protected requests to fail until another login | Request the current Firebase token before calls and retry once with forced refresh after 401 |
| React admin requested `GET /api/community/comments/`, but `CommentViewSet` had no list action | Comments moderation loaded a 405 response | Add `ListModelMixin`; targeted DRF/database test verifies paginated admin results |
| Profile serializer allowed callers to PATCH `is_active` | A user could deactivate their own local account through profile update | Mark `is_active` read-only alongside role and identity fields |
| User activate/suspend required SUPER_ADMIN even for farmer/buyer targets | Normal admin mutations returned 403 | Allow ADMIN for non-admin targets; retain self-protection and require SUPER_ADMIN for administrator targets |
| React exported disease create/update methods against read-only recommendation routes | Calls would return 405 if later invoked | Remove the unused unsupported client methods instead of adding duplicate write endpoints |
| Static inventory treated template IDs/query strings and router format suffixes as distinct failures/endpoints | Audit counts and mappings were misleading | Normalize template parameters, expand dynamic weather wrappers, remove format-suffix duplicates, and distinguish unused client helpers |

## Intentional partial or mock flows

- Payment transaction APIs persist real database records, but the default provider is `mock`.
- Development settings retain an explicitly selected deterministic disease mock for isolated legacy tests; production settings default to the bundled LiteRT model and reject mock providers.
- Database notifications are connected; push delivery/FCM remains incomplete and defaults to a mock provider.
- Weather contract tests use a mocked provider; live Open-Meteo and device geolocation were not exercised.
- Mandi APIs and stored data are connected; live AMIS ingestion was not executed during this audit.

## Duplicate, alias, and unused paths

- `/api/market-prices/`, `/current/`, and `/latest/` currently resolve the same latest-price behavior as compatibility aliases. They are not removed because clients may depend on them.
- `/api/accounts/me/` and `/api/profiles/me/` overlap in profile purpose. Flutter and React use accounts for core identity; the profiles path remains for profile/activity compatibility.
- `/api/accounts/admin-login/` is an unused legacy client helper. The visible React login uses Firebase Client SDK plus `/firebase-auth/`.
- The inventories list backend operations with no discovered visible Flutter/React caller as `UNUSED`; this does not mean the endpoint is unreachable to third-party clients.
- Thirty-two React API helper calls are exported but have no current page/component caller. They remain `UNUSED` rather than being counted as connected UI flows.

## Live verification gaps

- Firebase credential, refresh, revoked-token, 401, 403, and suspended-user behavior against the configured Firebase project.
- PostgreSQL-specific concurrency and row-locking tests.
- Real AMIS and Open-Meteo network calls.
- Android/iOS file upload, camera/gallery, device-token registration, and location permissions.
- Real payment provider and server-side FCM delivery.
- Live Android/iOS disease images across camera/gallery hardware, although real model execution and multipart API persistence are automated.

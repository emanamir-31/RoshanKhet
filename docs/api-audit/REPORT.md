# RoshanKhet API connectivity audit

Audit date: 2026-10-03 (Asia/Karachi)

## Inventory totals

- **Django:** 119 unique public API routes, representing **158 HTTP method/route operations** after excluding DRF format-suffix duplicates.
- **Flutter:** **41 concrete API calls**. The shared dynamic weather request is expanded into current, forecast, and alerts.
- **React admin:** **78 API client calls**.

### Status counts

| Inventory | CONNECTED | BROKEN | PARTIAL | MOCK | UNUSED | Total |
|---|---:|---:|---:|---:|---:|---:|
| Django operations | 72 | 0 | 4 | 0 | 82 | 158 |
| Flutter calls | 40 | 0 | 1 | 0 | 0 | 41 |
| React calls | 46 | 0 | 0 | 0 | 32 | 78 |
| **Combined source entries** | **158** | **0** | **5** | **0** | **114** | **277** |

`CONNECTED` in the CSV maps means an exact method/route match with a discovered UI/controller caller. It is still a source and mocked-contract conclusion unless a real HTTP/provider test is listed below. Backend operations without a discovered client caller remain `UNUSED`.

## Broken mappings found and fixes applied

1. Fixed React's deployed API base, which previously pointed non-local browsers to `127.0.0.1`.
2. Added Firebase token refresh to the shared React API client, including one forced-refresh retry after 401.
3. Added the missing admin comment collection endpoint behavior used by Community moderation.
4. Prevented profile PATCH from changing protected `is_active`.
5. Restored ADMIN access to activate/suspend non-admin users while keeping administrator targets restricted to SUPER_ADMIN and preventing self-suspension.
6. Removed unused React disease-write helpers that targeted read-only backend routes.
7. Improved audit normalization for UUID/template parameters, query builders, DRF format routes, UI usage, and dynamic weather calls.

No currently invoked Flutter or React call is left with an unmatched Django method/route in the generated maps.

## Request/response findings

- Flutter list services correctly unwrap DRF `results` for farms, inventory, orders, community, notifications, marketplace, mandi options, and scan-adjacent services.
- React pages generally retain the paginated response and pass `results` into tables.
- Marketplace listing, image multipart, order UUID/quantity/address/phone, payment order UUID, inventory initial quantity, feedback, community, weather coordinates/days, and PriceWatch percentage payloads match their serializers/handlers.
- Backend errors use the project exception handler; audited mutation UIs show failures rather than silently returning empty success data.

## Authentication findings

- Both clients use Firebase ID tokens as bearer tokens. Django verifies Firebase tokens and resolves local PostgreSQL users.
- No Django JWT/SimpleJWT conversion was introduced.
- Flutter obtains a token through `FirebaseAuth.currentUser.getIdToken()` on each protected request.
- React now obtains the current Firebase token before requests and retries a 401 once with `getIdToken(true)`.
- Live missing/expired/revoked token and role behavior still requires the configured Firebase project. Backend permission behavior is covered through DRF-authenticated tests.

## Duplicate/dead endpoints

- Market-price root/current/latest routes are compatible aliases and were retained.
- Accounts/profile `me` routes overlap but serve existing callers and activity compatibility.
- Legacy admin password login and many CRUD/detail helpers have no visible caller; they are recorded as `UNUSED`, not removed blindly.
- The full endpoint inventory identifies every unused operation and its handler.

## Mock flows intentionally remaining

- Disease development settings retain a deterministic mock for isolated tests. Production defaults to the bundled LiteRT model and rejects mock providers.
- Payment provider: development mock by default; transaction persistence remains connected.
- Push notification provider/FCM delivery: partial/mock; database notifications are connected.

## Tests executed

| Command | Result |
|---|---|
| `python manage.py check` | Passed: no system-check issues |
| Full `pytest -q` before fixes | 127 passed, 4 failed, 4 skipped; failures identified protected-profile and admin-permission regressions |
| Four affected regression tests after fixes | **4 passed** |
| New comment collection contract test | **1 passed** |
| Real LiteRT provider/API tests | **5 passed**, including preprocessing, threshold decisions, missing-model handling, concurrent requests, and persisted multipart analysis |
| Production `manage.py check` | **Passed** while loading and validating the bundled LiteRT model |
| Final full `pytest -q` | **137 passed, 0 failed, 4 skipped** |
| `flutter test` | **25 passed, 0 failed** |
| `flutter analyze` | Executed; exits nonzero with **96 existing warning/info findings** and no compilation error |
| `npm.cmd test` | **7 passed, 0 failed** |
| `npm.cmd run lint` | Exit 0; existing unused-import and React effect/dependency warnings remain |
| `npm.cmd run build` | Passed; existing bundle-size warning above 500 kB remains |
| `git diff --check` | Passed; Git printed line-ending conversion notices only |

Skipped PostgreSQL-marked tests are not counted as passed and require a configured PostgreSQL test database.

## Final module table

| Module | Flutter | React | Backend | Database | External provider | Overall status |
|---|---|---|---|---|---|---|
| Auth/profile | CONNECTED | CONNECTED | CONNECTED | CONNECTED | Firebase live pending | PARTIAL live verification |
| Farms/crops | CONNECTED for current mobile farm flows | Lists connected; unused CRUD helpers | CONNECTED | CONNECTED | None | CONNECTED/PARTIAL UI coverage |
| Marketplace | CONNECTED | CONNECTED moderation | CONNECTED | CONNECTED | Media storage | CONNECTED |
| Cart/orders | CONNECTED | CONNECTED reads | CONNECTED | CONNECTED | None | CONNECTED |
| Payments | PARTIAL | CONNECTED reads | CONNECTED | CONNECTED | Mock provider | PARTIAL |
| Inventory | CONNECTED | CONNECTED | CONNECTED | CONNECTED | None | CONNECTED |
| Mandi prices | CONNECTED | CONNECTED | CONNECTED | CONNECTED | AMIS live pending | PARTIAL live provider verification |
| Weather | CONNECTED | No active weather API UI | CONNECTED | Cache | Open-Meteo live pending | PARTIAL live provider/device verification |
| Notifications | CONNECTED DB flows | CONNECTED DB/broadcast | CONNECTED | CONNECTED | FCM incomplete | PARTIAL |
| Community | CONNECTED | CONNECTED moderation | CONNECTED | CONNECTED | None | CONNECTED |
| Feedback/reports/ratings | CONNECTED feedback | CONNECTED moderation; ratings helper unused | CONNECTED | CONNECTED | None | CONNECTED/PARTIAL UI coverage |
| Disease detection | CONNECTED analyze/history | CONNECTED reads | CONNECTED inference/persistence | CONNECTED | Local LiteRT MobileNetV3 | CONNECTED; live device images pending |
| Admin/audit | N/A; Flutter prototype removed | CONNECTED for active pages | CONNECTED | CONNECTED | Firebase user directory live pending | PARTIAL live verification |
| Health/readiness | CONNECTED health | UNUSED | CONNECTED | Readiness checks DB | None | CONNECTED/PARTIAL caller coverage |

## Artifacts

- `endpoint-inventory.csv`: every Django method/route operation with view, serializer, auth, permissions, fields, models, provider, status, and notes.
- `mobile-api-map.csv`: Flutter source call, method, route, backend match, auth, and status.
- `admin-api-map.csv`: React source call, method, route, backend match, auth, and status.
- `data-flow.md`: feature-by-feature trace.
- `issues.md`: fixed issues, aliases, unused calls, intentional mocks, and live gaps.

RoshanKhet is not claimed as fully verified in its deployment environment. Firebase, physical devices, PostgreSQL concurrency, AMIS, Open-Meteo, payment-provider, and FCM still have the live limitations stated above. The disease model itself is integrated and executes in automated provider/API tests.

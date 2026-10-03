# RoshanKhet interactive UI audit

Audit updated: 2026-10-03 (Asia/Karachi)

The inventory scans `mobile/lib/**/*.dart` and `admin-web/src/**/*.jsx`. Counts represent source-level control sites. A reusable component and each call site can be separate entries; runtime table rows are not multiplied. `PASS` requires an executed effect test. A handler in source is not proof. Live Firebase/backend/device behavior remains `NOT TESTED` unless it was actually exercised.

## A-B. Previous and new counts

| State | Controls | Inputs | Clickable | PASS | FAIL | NOT TESTED |
|---|---:|---:|---:|---:|---:|---:|
| Previous audit | 380 | 94 | 286 | 89 | 15 | 276 |
| Current audit | 372 | 93 | 279 | 94 | 0 | 278 |

| Current platform | Inputs | Clickable | PASS | FAIL | NOT TESTED | Total |
|---|---:|---:|---:|---:|---:|---:|
| Flutter | 64 | 176 | 52 | 0 | 188 | 240 |
| React admin | 29 | 103 | 42 | 0 | 90 | 132 |
| **Total** | **93** | **279** | **94** | **0** | **278** | **372** |

## C-E. Status interpretation

- **PASS: 94.** Each passing matrix row has narrow evidence tied to an executed widget/component test.
- **FAIL: 0.** All previously confirmed dead/prototype controls were removed or implemented.
- **NOT TESTED: 278.** These remain unverified. Source inspection does not promote them.

The app is not fully validated. The current automated suite uses explicit mocks at Firebase/network boundaries. No safe live Firebase project, seeded backend, or test farmer/buyer/admin credentials were supplied.

## F. Confirmed dead controls removed

- Removed `mobile/lib/Features/Checkout/checkout_screen.dart`, its smoke-test import, and its delayed fake-success flow. `/checkout`, Cart, and Listing Detail now resolve only to `Features/Buyer/CheckoutScreen.dart`.
- Removed the Flutter admin prototype, its `/admin` route constant/route, dashboard menu entry, and smoke-test entry. React remains the sole administration client.
- Removed the admin prototype's empty notification handler and SnackBar-only approve/reject controls as part of removing that unreachable duplicate client.

The dead controls remain removed. The current total also includes the newly connected disease crop selector, retry actions, and history refresh controls.

## G. Bugs fixed

- Implemented Price Alert against the existing backend contract instead of the former close-only sheet.
- Added commodity and market loading through the existing `ApiClient`, which preserves its production Firebase bearer-token interceptor.
- Added required commodity/market validation and a positive decimal percentage threshold capped at 100.
- Added one-request loading protection, visible load/submit errors, retry for option loading, and success closure/confirmation.
- Added a visible **Set Price Alert** control to Mandi Rates.
- Added a route-effect test proving Cart opens the production Buyer checkout.
- Preserved the earlier audit fixes for validation, duplicate submission, checkout partial failure, community actions, notification preferences, React mutations, errors, and table behavior.

The backend `PriceWatch` model supports commodity, optional city/district scope, percentage-change threshold, and enabled state. It does not support an absolute target price or above/below operator, so the mobile UI follows that contract rather than inventing unsupported fields.

## H. Files changed in this continuation

- `mobile/lib/Core/Network/MandiService.dart`
- `mobile/lib/Core/Routing/RouteNames.dart`
- `mobile/lib/Features/Home/dashboard_screen.dart`
- `mobile/lib/Features/Mandi/MandiHomeScreen.dart`
- `mobile/lib/Features/Mandi/PriceAlertSheet.dart`
- `mobile/lib/app.dart`
- `mobile/test/ui_controls_test.dart`
- `mobile/test/widget_test.dart`
- `docs/ui-audit/controls.csv`
- `docs/ui-audit/controls.md`
- `docs/ui-audit/evidence.json`
- `docs/ui-audit/counts.json`
- `docs/ui-audit/REPORT.md`
- Removed: `mobile/lib/Features/Checkout/checkout_screen.dart`
- Removed: `mobile/lib/Features/Admin/admin_dashboard_screen.dart`

Earlier audit and weather-module changes remain in the worktree and were preserved.

## I-J. Tests actually run and results

| Command | Result |
|---|---|
| `flutter test` | **25 passed, 0 failed** |
| `flutter analyze` | Executed; nonzero with **96 existing warning/info findings** and no compilation error. Findings are primarily existing filename conventions, deprecated APIs, unused code, and style guidance. |
| `npm.cmd test` | **7 passed, 0 failed** |
| `npm.cmd run lint` | Exit 0; existing unused-import and React effect/dependency warnings remain. |
| `npm.cmd run build` | Passed; Vite reports the existing bundle-size warning above 500 kB. |
| `git diff --check` | Passed after this update; Git may print line-ending conversion notices for existing generated platform files. |

The new Flutter tests observe the exact `POST market-prices/watches/` payload, duplicate-submit lock, validation, successful close, and Cart-to-Buyer-checkout navigation. Existing tests continue to observe request payloads, state/store changes, navigation, visible errors, loading locks, and refresh effects.

## K. Remaining live/manual tests

- Run Android/iOS camera, gallery, permissions, picker cancellation, keyboards, Firebase login/signup/reset/Google sign-in/logout, and small-screen behavior.
- Use seeded farmer and buyer accounts to verify farms/crops, listings and images, stock reservation, partial checkout failure, payment provider results, order cancellation, notifications, community, feedback, profile persistence, and PriceWatch notifications.
- Use a seeded admin account to verify every page's filters, pagination, details, moderation, account management, inventory, broadcasts, reports, mandi activation, settings, and logout.
- Verify destructive confirmations and rollback behavior against real backend failures.
- Add browser E2E only when a reachable resettable backend, safe Firebase project, and test accounts are available.
- Resolve the 278 remaining matrix entries one screen at a time; they remain `NOT TESTED` until an automated effect test or recorded live/manual result exists.

## L. Remaining placeholders

- Disease analysis and history now use the Django multipart API and bundled LiteRT model. Live Android/iOS camera/gallery permission and real field-image behavior still require device verification.
- Payment-provider behavior is mocked at the service boundary in widget tests and is not a real provider end-to-end result.
- The removed Flutter admin is intentionally absent; React is the implemented admin interface.

## Full matrix

- `controls.csv`: machine-readable inventory with file, line, screen, type, handler, expected effect, validation, candidate endpoint, status, and evidence.
- `controls.md`: the same inventory as a Markdown table.
- `evidence.json`: narrow PASS/FAIL promotion rules backed by named tests.
- `counts.json`: generated platform totals.

The project must not be described as 100% UI validated while 278 controls remain `NOT TESTED` and the live dependencies above are unavailable.

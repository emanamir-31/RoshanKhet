# Phase 19 Flutter Authentication UI Report

Date: 2026-10-25

## Decision

**Flutter Farmer/Buyer authentication: NOT VERIFIED. Production readiness: NOT READY.** The actual Flutter Web UI was rendered and interacted with in Chrome, but it did not use the intended Firebase Authentication Emulator. Signup/login requests went to Firebase Cloud and the resulting ID token identified project `roshan-khet`; the isolated Django backend expected `demo-roshankhet` and correctly rejected it. No further credential submissions were made after detecting this mismatch.

## Environment

- The Flutter SDK remained blocked: `flutter.bat.lock` and `cache\\lockfile` retained old timestamps; `flutter doctor -v`, started once in Phase 18, remained stuck in a Flutter batch process without a Dart child and was stopped by its exact PID. No SDK locks were deleted.
- Existing build `mobile/build/web` rendered through ChromeDriver at `http://127.0.0.1:5510`. Its compiled JavaScript contained API base `http://127.0.0.1:8015/api/`, emulator host `127.0.0.1:9099`, and demo project ID. It also retained Firebase web options with actual project ID `roshan-khet`.
- Firebase Emulator started on loopback `127.0.0.1:9099` for project `demo-roshankhet`. The isolated PostgreSQL Django server ran on loopback `127.0.0.1:8015` with a generated restricted role and database. Migrations completed and `/api/health/` returned 200.
- A fresh ChromeDriver session rendered the actual Flutter app and moved through language selection, onboarding, login, and signup. Chrome network performance entries for the signup/login operations showed requests to `https://identitytoolkit.googleapis.com/v1/accounts:signUp` and `accounts:signInWithPassword`, not the local Auth Emulator. Django rejected the resulting token with audience `roshan-khet` when it expected `demo-roshankhet`.
- The app displayed profile completion after the signup action, indicating Firebase Cloud accepted account creation. The account used a disposable test address (`phase19-farmer-01@example.test`); a cloud account may therefore have been created. No attempt was made to alter or delete it. An operator should inspect Firebase project `roshan-khet` and remove the disposable account if present.
- All temporary PostgreSQL test databases and the generated role were removed with exact-name/owner verification. Test server, static server, ChromeDriver and emulator were stopped. Existing Django processes on port 8000 were left untouched. The OS UDP listener on 4500 belongs to `svchost` and was left untouched.

## Flow results

| Flow | Result | Evidence |
|---|---|---|
| Flutter app render in Chrome | **PASSED** | Actual rendered Flutter language screen, login screen, and signup screen observed. |
| Farmer registration through UI | **FAILED — unsafe project mismatch** | UI submitted signup; browser requests went to Firebase Cloud, not emulator. Test stopped after detecting the project mismatch. |
| Firebase Emulator account creation from Flutter | **FAILED** | No Auth Emulator request was observed for the UI signup. |
| Django onboarding and PostgreSQL profile mapping | **NOT VERIFIED** | No onboarding request succeeded; Django returned 401 for the Cloud token. |
| Farmer home navigation | **NOT VERIFIED** | Profile completion was not submitted. |
| Buyer registration/login/home | **NOT VERIFIED** | Not attempted after the project mismatch was found. |
| Login, session restore, refresh, logout, account switching | **NOT VERIFIED** | No valid emulator-backed Flutter session was established. |
| Validation and disabled/backend failure cases | **NOT VERIFIED** | Not run after the test was stopped for safety. |
| Django health on isolated PostgreSQL | **PASSED** | `GET /api/health/` returned 200; the service connected to the generated PostgreSQL database. |
| Test database/role cleanup | **PASSED** | Exact generated database and owner checks passed; no `rkh_p19_*` role or `roshan_khet_p19_*` database remains. |

## Required fix before another UI run

Do not use the existing compiled build for auth tests. Build the Flutter Web app from current source using an accessible Flutter SDK and explicit demo project configuration:

```powershell
cd mobile
flutter build web --debug `
  --dart-define=FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1 `
  --dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099 `
  --dart-define=FIREBASE_PROJECT_ID=demo-roshankhet `
  --dart-define=API_BASE_URL=http://127.0.0.1:8015/api/
```

Before entering test credentials, inspect Chrome Network and confirm Firebase Auth requests go to `127.0.0.1:9099` and the app displays emulator mode. Confirm the emulator-issued token audience is `demo-roshankhet` against the isolated Django service. If Flutter SDK remains unavailable, resolve the SDK batch/cache lock in the regular user environment without deleting a lock owned by a running Flutter process.

## Changes

- No application source, Admin Web, production config, or Git history was changed.
- Added this report only.
- Historical Firebase service-account credential exposure remains unresolved and is an independent production blocker.

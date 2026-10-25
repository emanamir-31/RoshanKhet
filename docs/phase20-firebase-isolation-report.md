# Phase 20 Firebase Environment Isolation Report

Date: 2026-10-25

## Decision

**Flutter UI authentication: NOT VERIFIED. Production readiness: NOT READY.** A fail-closed emulator configuration and browser network guard were added, but the required Flutter Web rebuild could not run because the Flutter command wrapper remained stuck at SDK startup. No auth credentials were entered in Phase 20.

## Root cause and evidence

- The existing `main.dart` already attempted to override the configured Firebase project ID and call `useAuthEmulator` before `runApp`. The compiled bundle inspected in Phase 19 contained `demo-roshankhet`, `127.0.0.1:9099`, and the isolated API URL.
- Despite those source and bundle values, Chrome's Phase 19 network entries showed signup and login requests sent to Firebase Cloud Identity Toolkit. Django rejected the resulting token because its audience was `roshan-khet` while the isolated backend expected `demo-roshankhet`.
- Therefore, the confirmed application-level root cause was missing runtime attestation and fail-closed protection: no check verified the effective Firebase app project or FlutterFire emulator registration before auth operations, and there was no browser guard blocking Firebase Cloud auth endpoints. The exact lower-level reason the prior runtime used Cloud despite the compiled emulator call was not established; no claim is made that stale service-worker state caused it.

## Changes

- Added `mobile/lib/Core/Config/auth_environment.dart` to require the exact demo project, loopback Auth Emulator (`127.0.0.1:9099`) and isolated loopback API in strict test builds; verify the effective Firebase app project and FlutterFire's registered emulator origin; and block auth operations before preflight.
- Added platform-specific emulator-origin inspection helpers. The test-required path enables the web network guard before Firebase initialization.
- Added `mobile/web/firebase_auth_network_guard.js`, included before Flutter bootstrap. In strict test builds it blocks requests to Firebase Cloud Identity Toolkit and Secure Token endpoints through both Fetch and XMLHttpRequest. It is inactive in normal builds.
- Updated `mobile/lib/main.dart` to validate configuration, initialize with the demo project ID, verify the initialized app, then connect/attest the emulator before `runApp`.
- Added auth-operation guards to email/password and Google sign-in, plus direct password-reset UI operation.
- Updated `backend/scripts/firebase_auth_emulator_smoke.py` to pass `FIREBASE_AUTH_EMULATOR_REQUIRED=true` and to fail before migrations if Django project, emulator host, PostgreSQL engine, generated DB name, or connected DB do not match isolated smoke settings.
- Added a preflight assertion to the Flutter integration test before any test credentials are entered.
- Added Dart configuration tests and a Node browser-network-guard test.

## Verification

| Check | Result | Evidence |
|---|---|---|
| Node Firebase network-guard test | **PASSED** | `cd mobile; node test/firebase_auth_network_guard_test.js` blocked both cloud auth hosts via Fetch and XHR while allowing the local emulator and normal-build requests. |
| Dart analysis of changed Dart files | **PASSED** | Direct Dart SDK analyzer exited 0. It reported one existing naming info for `AuthServices.dart`; no type errors. |
| Python smoke-runner syntax | **PASSED** | `python -m py_compile backend/scripts/firebase_auth_emulator_smoke.py`. |
| Flutter SDK version/build | **BLOCKED / NOT VERIFIED** | Direct bundled Dart executable works. `flutter build web --debug --no-pub` with required emulator defines stalled at Flutter startup with no output; the exact command was interrupted. Old cache lock files remained, and no cache file was deleted. |
| Flutter unit tests / Flutter analyzer / Web build | **NOT VERIFIED** | Flutter CLI remained blocked. Direct Dart analyzer is not a substitute for Flutter test/build execution. |
| Browser runtime preflight | **NOT VERIFIED** | The new code could not be rebuilt/launched. No post-guard Chrome network capture was performed. |
| Farmer/Buyer UI authentication | **NOT VERIFIED** | No signup, login, onboarding, session, or account-switch test was attempted after the Phase 19 cloud mismatch. |
| Isolated PostgreSQL/Django preflight | **NOT RUN** | No new test services were started because the fresh Flutter build prerequisite failed. |
| Cloud test-account lookup/removal | **NOT VERIFIED** | The Phase 19 disposable account still requires owner verification. The compromised service-account key was not used. Firebase CLI local login metadata showed one account, but CLI operations that access Firebase configuration failed with an OS `EPERM` write restriction. No cloud account changes were made. |
| `git diff --check` | **PASSED** | No whitespace errors in the worktree diff. |

## Required next steps

1. Resolve Flutter SDK wrapper/cache access in the normal user environment without deleting an actively owned lock. Rebuild from `mobile` using the exact defines below.
2. Launch a fresh Chrome profile. Before entering credentials, verify the app reaches the language/login screens, effective app project is `demo-roshankhet`, FlutterFire's `[DEFAULT]-firebaseEmulatorOrigin` session entry equals `http://127.0.0.1:9099`, Django reports demo project settings, and the browser guard blocks cloud Auth endpoints.
3. Run `flutter test`, `flutter analyze`, Flutter Web build, and the Flutter integration test. Then perform Farmer and Buyer UI journeys only after that preflight passes.
4. Have the Firebase project owner inspect `roshan-khet` for `phase19-farmer-01@example.test` and remove it only if confirmed as the disposable Phase 19 account.

Build command:

```powershell
cd mobile
flutter build web --debug --no-pub `
  --dart-define=FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1 `
  --dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099 `
  --dart-define=FIREBASE_PROJECT_ID=demo-roshankhet `
  --dart-define=FIREBASE_AUTH_EMULATOR_REQUIRED=true `
  --dart-define=API_BASE_URL=http://127.0.0.1:8015/api/
```

No production credentials, accounts, database settings, Admin Web files, or Git history were changed. The historical service-account exposure remains a separate launch blocker.

# Phase 17 Flutter Web Startup and Authentication E2E Report

Date: 2026-10-25

## Decision

**Production readiness: NOT READY.** The normal Flutter Web app rendered in Chrome and reached login/signup against the Firebase Auth Emulator and an isolated PostgreSQL-backed Django server. The established Flutter `integration_test` runner could not start because the Flutter SDK cache lock was held by pre-existing long-lived Dart processes. Firebase Web SDK emulator checks against isolated PostgreSQL passed; Flutter Farmer/Buyer UI auth journeys and Android device testing remain unverified. The historically exposed Firebase service-account key has not been revoked.

## Environment and isolation

- Chrome `155.0.8059.86` and workspace-local ChromeDriver `155.0.8059.39` were compatible. The WebDriver status endpoint responded and Chrome opened a real headless browser session.
- Firebase Auth Emulator ran as project `demo-roshankhet` on `127.0.0.1:9099`; it was stopped after testing.
- Django's smoke server used loopback port `8015`. Port `8000` remains bound by pre-existing Django `manage.py runserver` processes 18508 and 21712 (both `python.exe`). Neither process was stopped or modified.
- Each PostgreSQL run used a generated restricted role and random `roshan_khet_auth_smoke_*` database. The role had `CREATEDB`, no superuser or role-creation privileges. Interrupted Phase 17 runs left three generated smoke DBs; their names, owner and zero active connections were checked before removal. The role was removed after confirming it owned no DBs. The separate manually provisioned Phase 17 DB and role were also removed by exact name/owner checks. Existing application databases were not targeted.
- Admin Web and Flutter received only demo project/emulator settings. No cloud Firebase credentials were used.
- The normal Flutter app was launched with `flutter run -d web-server` at `127.0.0.1:5510`, using demo Auth Emulator defines and API URL `127.0.0.1:8015`. Chrome rendered the app. Before Django started, the app showed its designed server-unavailable screen after `ERR_CONNECTION_REFUSED`; with Django running on the generated PostgreSQL database, it advanced through language/onboarding to login and signup. This was an actual browser run, not the Flutter integration-test driver.
- Browser viewport size initially placed lower form controls outside the viewport; Chrome was resized to a desktop-sized window before manual form inspection. The signup screen rendered and the Google Sign-In client metadata assertion did not recur. Form submission did not complete an app-level signup, so no Flutter UI authentication flow is counted passed.
- The signup screen's checked/unchecked terms state and field lengths were inspected without displaying typed credentials. Its browser form showed all four inputs present and nonempty, but `form.checkValidity()` returned `false` without attributing the native invalid state to an individual field. The UI journey therefore remains **NOT VERIFIED**, not a confirmed app defect.
- `flutter drive` was attempted via the repository's integration runner. It stalled before emitting Flutter-driver results. Inspection found `C:\flutter\bin\cache\flutter.bat.lock` and `lockfile` dated at 7:54 PM, held during this run by pre-existing Dart processes that started at 7:54 PM and were still running. Those processes and lock files were not altered. An initial runner attempt also collided with the manual ChromeDriver on port 4444; that manually started driver was stopped before retrying.
- Three interrupted smoke attempts each created a fresh `roshan_khet_auth_smoke_*` PostgreSQL database before reaching Flutter drive. Each database name, owner (the generated restricted role), and zero active-connection count was verified before dropping. The generated role had no remaining owned databases and was then removed. The manually provisioned `roshan_khet_p17_*` database and role were also removed by exact name/owner checks. Existing application databases were not targeted.
- ChromeDriver, emulator, test server, browser sessions, and temporary database resources were stopped or removed after testing.

## Test results

| Test | Result | Evidence |
|---|---|---|
| ChromeDriver version/startup/WebDriver navigation | **PASSED** | Driver `155.0.8059.39`; Chrome `155.0.8059.86`; status endpoint ready and a Chrome navigation succeeded. |
| PostgreSQL-backed Auth Emulator backend smoke | **PASSED** | Signup, duplicate registration, email verification, password login/rejection/reset, token refresh/revocation, UID/role mapping, bearer APIs, disabled account, ownership, Admin/Super Admin permissions, and no Django cookie session. |
| Firebase Web SDK emulator checks via smoke runner | **PASSED** | Isolated PostgreSQL smoke emitted passes for emulator signup/ID token, duplicate rejection, email verification, Django onboarding/bearer/profile mapping, password reset, invalid-password handling, forced token refresh, and logout. These use Firebase Web SDK against the Auth Emulator; they are not cloud-provider tests or Flutter UI tests. |
| Normal Flutter Web app startup in Chrome | **PASSED** | `flutter run -d web-server` rendered the actual app; with backend healthy it reached login and signup UI. |
| Flutter app signup/login Farmer and Buyer flows | **NOT VERIFIED** | Manual browser session did not complete form submission. `flutter drive` was blocked before test results by the SDK cache lock held by pre-existing Dart processes. |
| Flutter web Google Sign-In metadata regression | **PASSED (startup only)** | The prior plugin assertion did not recur when opening signup after adding the existing public OAuth client ID meta tag. Google sign-in itself was not tested. |
| Flutter SDK cache lock root cause | **IDENTIFIED; NOT RESOLVED** | `flutter.bat.lock` and Flutter `cache\lockfile` remained held by pre-existing Dart processes. No lock deletion or process termination was performed. |
| Live Firebase cloud-provider authentication | **NOT VERIFIED** | All authentication checks used the Auth Emulator. |
| Admin Web real Chrome login and authorization | **PASSED** | Authorized Admin signed in; Farmer/Buyer role was rejected; forged `admin_user` localStorage did not unlock the console; backend `/me` revalidated role. |
| Admin Web browser persistence | **PASSED** | Page refresh, second tab, and a fresh Chrome process reusing the isolated profile restored an authorized Firebase Admin session. |
| Admin Web logout/security | **PASSED** | Logout returned to login, Buyer account switching was rejected, disabled Admin was rejected after refresh, backend-down logout cleared Firebase state, and Back did not expose the console. |
| Firebase token expiry and automatic UI refresh | **NOT VERIFIED** | Backend smoke exchanged and accepted a refreshed emulator token; expiration/refresh behavior in the real Flutter or Admin browser session was not forced. |
| Admin Web Vitest suite | **PASSED** | `npm.cmd test -- --run`: 12 tests passed. |
| Flutter unit/widget suite | **PASSED** | `flutter test`: 35 tests passed. |
| Flutter analyzer | **PASSED** | Modified integration test, driver, and auth service: no issues found. |
| Flutter Web debug build | **PASSED** | `flutter build web --debug` with demo emulator defines; output included the web Google Sign-In client metadata. |
| Flutter Web integration runner startup | **BLOCKED / NOT VERIFIED** | `flutter drive` did not reach app test results. The SDK's `flutter.bat.lock` and `cache\\lockfile` were held by pre-existing Dart processes. These processes and locks were left untouched. The earlier DevHandler/AppConnectionException remains the Phase 16 failure history. |
| Flutter Farmer/Buyer UI E2E | **NOT VERIFIED** | Normal Flutter Web startup rendered login/signup, and the prior Google client ID assertion did not recur. Signup/login was not completed in the browser. `flutter drive` was blocked by the SDK lock. |
| Flutter Web SDK emulator checks | **PASSED** | The repository smoke runner passed Web SDK signup/token, duplicate rejection, email verification, backend onboarding/bearer/profile mapping, password reset, invalid password, forced refresh and logout against isolated PostgreSQL. |
| Android device/AVD authentication | **NOT VERIFIED** | No Android device or configured AVD was available; Android SDK licenses are not accepted. |
| Live Firebase cloud-provider authentication | **NOT VERIFIED** | All authentication E2E checks used the Auth Emulator. |
| Full 182-test Django suite | **NOT RUN THIS PHASE** | Phase 13 recorded 182 passing tests against isolated PostgreSQL; no Django application logic changed in Phase 16. |
| Python smoke-runner syntax and Git diff checks | **PASSED** | `python -m py_compile backend/scripts/firebase_auth_emulator_smoke.py`; `git diff --check`. |

## Confirmed fix and changes

The Flutter Web signup screen constructed `GoogleSignIn` even for email/password registration. The Web plugin raised an assertion because the page had no `google-signin-client_id` meta tag. The existing OAuth web client ID already configured in the Android Firebase JSON matched the ID used by `AuthService`; the same existing public client ID was added as hidden metadata to `mobile/web/index.html`. The web build passed with the metadata present, but a post-fix real Flutter signup remains unverified because the debug runner did not attach.

The Flutter integration test now scrolls registration and profile controls into view before tapping. The existing smoke runner gained optional real Flutter Web and Admin Chrome test entrypoints and an explicit loopback HTTP port. `firebase.json` pins the Auth Emulator host to `127.0.0.1`; `.gitignore` excludes the workspace-local ChromeDriver binary.

Phase 16 files changed (from prior phase):

- `.gitignore`
- `firebase.json`
- `backend/scripts/firebase_auth_emulator_smoke.py`
- `mobile/integration_test/auth_emulator_flow_test.dart`
- `mobile/web/index.html`
- `docs/phase16-authentication-e2e-report.md`

Phase 17 changed only this report; no application source or configuration files were modified.

The working tree also contains broader Phase 9–14 modifications; they were left intact.

## Credential exposure and remaining actions

`backend/firebase-key.json` is absent from the current Git index, but its credential remains in historical commit `d90524c`. No cloud key was revoked or rotated; no history rewrite was performed. Treat the credential as compromised. An operator must revoke the historical key in Cloud IAM, provision and verify a secure replacement, coordinate repository history remediation with collaborators, and confirm the old key is unusable. See [authentication-security-closure.md](authentication-security-closure.md).

## Android manual verification

Before device testing, install Android command-line tools/platform tools and a system image, accept the Android SDK licenses, and create/start an AVD or attach an Android device. Verify `adb devices -l` shows the test device. Start the emulator and isolated PostgreSQL-backed Django server on `127.0.0.1:8015`, then run from `mobile`:

```powershell
flutter run -d <android-device-id> `
  --dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2 `
  --dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099 `
  --dart-define=FIREBASE_PROJECT_ID=demo-roshankhet `
  --dart-define=API_BASE_URL=http://10.0.2.2:8015/api/
```

Register a disposable Farmer and Buyer, complete profiles, verify role-specific homes and authenticated `/accounts/me/` requests, test invalid-password handling, force-stop/reopen for session restoration, log out and switch accounts, then disable one test account and confirm protected access is rejected. Keep this device checklist **NOT VERIFIED** until executed on Android.

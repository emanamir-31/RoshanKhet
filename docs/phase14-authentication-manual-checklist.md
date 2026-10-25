# Phase 14 Manual Authentication Checklist

Use only Firebase Auth Emulator accounts and a disposable PostgreSQL database. Never use the `roshan_khet` application database or production Firebase project for these checks.

## Prerequisites

- Start the Auth Emulator from the repository root: `firebase emulators:start --only auth --project demo-roshankhet`.
- Provision an empty PostgreSQL test database with a dedicated restricted test role. Set `DATABASE_URL` to that database in the backend shell. Confirm the active target before migrating:

  ```powershell
  python manage.py shell -c "from django.db import connection; print(connection.vendor, connection.settings_dict['NAME'])"
  ```

- Stop if the engine is not `postgresql` or the database name is `roshan_khet`. Then run `python manage.py migrate` and start Django on an unused loopback port such as `127.0.0.1:8015`. Port 8000 was already occupied by pre-existing server processes during Phase 15; do not stop them.
- Set backend emulator environment only in that shell: `FIREBASE_PROJECT_ID=demo-roshankhet`, `FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099`, `FIREBASE_CHECK_REVOKED=False`, and empty `FIREBASE_CREDENTIALS_PATH` / `FIREBASE_CREDENTIALS_JSON`.
- Use fresh `example.test` emails and emulator-only passwords. Do not enter production credentials.

## Flutter on an Android Emulator

Flutter 3.44.8 and Dart 3.12.2 are available. Initial SDK cache access failed because the sandbox account cannot write to the SDK cache; no Flutter/Dart owner process was found. Doctor, tests, and web build ran through an authorized process-scoped invocation; no global SDK permissions were changed. No Android AVD or attached Android device is configured (`emulator -list-avds` and `adb devices -l` were empty). Chrome and Edge are available.

With a running Android AVD and the backend/emulator above, run from `mobile`:

```powershell
flutter run -d <android-device-id> `
  --dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2 `
  --dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099 `
  --dart-define=FIREBASE_PROJECT_ID=demo-roshankhet `
  --dart-define=API_BASE_URL=http://10.0.2.2:8015/api/
```

- [ ] Register a new Farmer with a fresh emulator email; complete the profile and confirm the farmer dashboard appears.
- [ ] Log out, register a different Buyer account, complete its profile, and confirm buyer navigation.
- [ ] Verify correct login succeeds and incorrect password remains on the login screen with a useful error.
- [ ] Confirm the profile endpoint returns the correct role and Firebase UID-backed account; confirm API requests carry a Firebase bearer token and no Django session is created.
- [ ] Force-stop and reopen the app. Confirm Firebase auth restoration waits for the backend profile and routes to the correct role home.
- [ ] Disable the backend account in the disposable database, restart, and confirm protected screens do not open.
- [ ] Revoke the emulator refresh token, retry a protected API operation, and confirm the session is rejected and the user returns to login.
- [ ] Stop the backend and verify registration/login show the server-unavailable state; restart and retry.
- [ ] Log out and confirm reopening does not restore the prior account. Sign in with the other test account and confirm no prior profile is shown.
- [ ] Repeat a fresh registration and login for both roles; record any device-only failures.

## Admin Web in Chrome or Edge

Start Vite from `admin-web` with process-local emulator settings (do not write these to a tracked env file):

```powershell
$env:VITE_FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1'
$env:VITE_FIREBASE_AUTH_EMULATOR_PORT = '9099'
$env:VITE_FIREBASE_PROJECT_ID = 'demo-roshankhet'
$env:VITE_API_BASE_URL = 'http://localhost:8015/api'
npm run dev -- --host 127.0.0.1
```

Create a fresh Firebase Emulator user, then create a matching **ADMIN** row only in the disposable PostgreSQL database with that emulator UID. Open `http://localhost:5173` in a normal browser window.

- [ ] Authorized Admin signs in and reaches the console; confirm `/accounts/me/` and admin API requests use the Firebase bearer token.
- [ ] Farmer/Buyer Firebase credentials cannot enter the console, even if `admin_user` in local storage is edited to claim an admin role.
- [ ] Refresh the page, open a second tab, and close/reopen the browser. Confirm Firebaseâ€™s existing browser persistence policy restores only a backend-authorized Admin session.
- [ ] While auth is restoring, confirm only the authentication loading state appears; no dashboard or protected content is shown early.
- [ ] Sign out, then use browser Back and refresh. Confirm protected content remains unavailable and both Firebase auth and client token state are cleared.
- [ ] Switch to another emulator account and confirm the prior Admin view and user-specific state do not remain.
- [ ] Disable the Admin backend account or revoke its emulator token; confirm protected APIs reject it and the console returns to login.
- [ ] Stop Django and verify no protected content is exposed from cached `admin_user` state. Restart Django and retry.
- [ ] Inspect browser network requests for bearer-token placement and confirm tokens are not written to application logs.

## Cleanup

- Stop the emulator, Django, Vite, and the AVD.
- Retain test data only until results are recorded. Before removing any manually provisioned PostgreSQL database, verify its exact random test name and owner; never target `roshan_khet` or a production database.
- Emulator behavior does not establish live Firebase cloud-provider behavior. Test that separately only in an authorized isolated Firebase project.

## Phase 15 execution status

- `flutter doctor -v`: PASSED for Flutter, Windows, Chrome, and network; Android licenses are not accepted and Visual Studio is not installed.
- `flutter devices`: Windows, Chrome, Edge available; no Android device/AVD.
- `flutter test`: PASSED, 35 tests (recorded before integration-driver dependency additions).
- `flutter analyze` on the integration test, driver, splash screen, and widget tests: PASSED with no issues.
- `flutter build web --debug` with emulator configuration: PASSED.
- `flutter drive` against Chrome: NOT VERIFIED; the test never started because no ChromeDriver was available at `localhost:4444`.
- Browser persistence flows: NOT VERIFIED; browser automation was unavailable. Run the checklist above in Chrome or Edge.
- PostgreSQL emulator smoke: NOT VERIFIED in this phase. A fresh isolated database was migrated, but port 8000 was occupied by pre-existing services; the Flutter driver run did not establish a controlled end-to-end backend target. The temporary database and role were removed after verifying their random names and ownership.
- Auth Emulator was started on `127.0.0.1:9099` and shut down; it is no longer listening.
- No live Firebase cloud-provider test was performed.

The workspace already contains broader Phase 9–14 changes. This phase adds the Flutter integration test/driver, SDK `integration_test` dependency, and this checklist update. Review the full working tree before committing; pre-existing changes have not been reverted.

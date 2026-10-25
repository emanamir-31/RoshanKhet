# Authentication security closure

## Exposed Firebase service-account key

`backend/firebase-key.json` was tracked beginning in commit `d90524c` (2026-09-11). It has been removed from the working tree and current Git index, and the ignore rules are staged with the deletion. The historical commit still contains the credential. No Git history rewrite or force-push was performed.

Treat the key as compromised until it has been disabled and deleted in Google Cloud:

1. Open Google Cloud Console for Firebase project `roshan-khet` and go to **IAM & Admin → Service Accounts**.
2. Locate the Firebase Admin SDK service account associated with the exposed file. Open **Keys** and disable, then delete, the exposed key. Do not delete the service account itself unless the project owner confirms it is unused.
3. Review Cloud Audit Logs for unexpected service-account activity from the exposure date onward and review the account's IAM roles. Remove permissions that are not needed.
4. If the backend needs Admin SDK access, issue a replacement credential only after confirming the least-privilege role. Prefer workload identity / Application Default Credentials or inject `FIREBASE_CREDENTIALS_JSON` from a secret manager. For a protected file deployment, set `FIREBASE_CREDENTIALS_PATH` to a file outside the repository and restrict its filesystem permissions.
5. Update the deployment's secret/configuration, restart the affected backend workers and management jobs, then verify Firebase Admin operations and token revocation checks. Do not put the replacement key in Git, an image layer, or build logs.
6. Purge the historical key from Git history only through the repository owner's coordinated history-rewrite process, after notifying all clone/branch owners. Rotate first; history rewriting does not invalidate the key.

Affected service: the Django backend's Firebase Admin SDK uses this credential for Firebase token verification/revocation, Firebase account administration, and related admin operations. Firebase client SDK configuration in Flutter and the web console is separate and does not use this service-account private key.

## Secure credential configuration

The backend supports `FIREBASE_CREDENTIALS_JSON`, `FIREBASE_CREDENTIALS_PATH`, and Google Application Default Credentials. `.env.example` documents those choices. `backend/firebase-key.json` and `backend/firebase-credentials*.json` are ignored so local credential files are not added accidentally.

The ignored local `backend/.env` still references the removed `firebase-key.json`; this was confirmed by the initial emulator integration attempt. Remove that stale setting or replace it with an approved secret-manager/ADC configuration before running non-emulator Admin SDK operations. The emulator smoke script clears both credential settings and proves it does not need the exposed file.

## Firebase Auth Emulator verification

The Firebase CLI originally resolved its configuration under the user's `.config` directory. Setting `XDG_CONFIG_HOME` and `XDG_CACHE_HOME` to ignored workspace-local directories allowed it to run without administrator privileges. `firebase.json` configures the Auth Emulator on port 9099 with the UI disabled and demo project `demo-roshankhet`.

Start it from the repository root in PowerShell:

```powershell
$env:XDG_CONFIG_HOME = Join-Path (Get-Location) '.firebase-cli-state'
$env:XDG_CACHE_HOME = Join-Path (Get-Location) '.firebase-cli-cache'
firebase.cmd emulators:start --only auth --project demo-roshankhet
```

In a second terminal, from `backend`, run:

```powershell
python scripts\firebase_auth_emulator_smoke.py
```

The script refuses non-local hosts and non-demo project IDs, starts Django against a temporary SQLite database, and exercises Firebase Emulator-issued tokens through the Firebase Web SDK and Django HTTP API. Its remaining role and ownership assertions use Django's in-process API client with tokens from the same emulator. It reports success for signup, verification/reset actions, login errors, duplicate signup, refresh, revocation, UID mapping, roles, disabled users, ownership, protected APIs, and bearer/session behavior. No cloud Firebase project or production account is used.

Flutter emulator mode is opt-in with `--dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2` (Android emulator) or `127.0.0.1` (desktop/web), `--dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099`, and `--dart-define=FIREBASE_PROJECT_ID=demo-roshankhet`. Set `API_BASE_URL` to the local Django server. Emulator mode is debug-only, and push-token startup is skipped. Admin web mode uses `VITE_FIREBASE_PROJECT_ID=demo-roshankhet`, `VITE_FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1`, and port 9099; production builds reject emulator settings.

The Web SDK integration path and backend were exercised together. Flutter was not run against the emulator because no Android/iOS device or simulator was attached. Browser-based session persistence/restoration was not exercised. Email/reset action codes were applied directly through emulator-generated codes; the emulator does not deliver real email.

## Separate cloud-test project procedure

Cloud verification remains a human-run step and must use a newly created non-production Firebase project. Enable Email/Password authentication and configure the FlutterFire and web client options for that test project. Set backend `FIREBASE_PROJECT_ID` to the test project's ID, `FIREBASE_CHECK_REVOKED=True`, and supply Admin SDK credentials through workload identity/ADC or a secret manager. Point the backend at a new isolated test database; do not reuse the production database. Create only throwaway test users, then verify signup, email delivery and link application, login failures, refresh, logout, disabled-user rejection, and revoked-token rejection. Record provider email delivery separately from emulator action-code tests. Delete test users and the test project after retaining the results. Never copy a production service-account key into the test environment or source tree.

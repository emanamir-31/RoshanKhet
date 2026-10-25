"""Exercise Firebase Auth Emulator tokens against Django in a disposable PostgreSQL DB."""

import atexit
import json
import os
from pathlib import Path
import sys
import subprocess
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

import firebase_admin
import psycopg
from psycopg import sql
from urllib.parse import urlsplit, urlunsplit


EMULATOR_HOST = os.environ.get("FIREBASE_AUTH_EMULATOR_HOST", "127.0.0.1:9099")
PROJECT_ID = os.environ.get("FIREBASE_PROJECT_ID", "demo-roshankhet")
API_KEY = "emulator-api-key"

if EMULATOR_HOST not in {"127.0.0.1:9099", "localhost:9099"}:
    raise SystemExit("Refusing to use a non-local Firebase Auth emulator host.")
if PROJECT_ID != "demo-roshankhet":
    raise SystemExit("Refusing to run outside the demo-roshankhet project.")

os.environ["DJANGO_SETTINGS_MODULE"] = "config.settings.development"
os.environ["FIREBASE_PROJECT_ID"] = PROJECT_ID
os.environ["FIREBASE_AUTH_EMULATOR_HOST"] = EMULATOR_HOST
os.environ["FIREBASE_CHECK_REVOKED"] = "False"
os.environ["FIREBASE_CREDENTIALS_PATH"] = ""
os.environ["FIREBASE_CREDENTIALS_JSON"] = ""

workspace_root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(workspace_root / "backend"))
test_admin_url = os.environ.get("ROSHAN_POSTGRES_TEST_URL", "")
parsed_admin_url = urlsplit(test_admin_url)
if parsed_admin_url.scheme not in {"postgres", "postgresql", "postgresql+psycopg"}:
    raise SystemExit("Set ROSHAN_POSTGRES_TEST_URL to a restricted PostgreSQL test role URL.")
if parsed_admin_url.path.strip("/") != "postgres":
    raise SystemExit("ROSHAN_POSTGRES_TEST_URL must connect to the PostgreSQL maintenance database 'postgres'.")

test_database_name = f"roshan_khet_auth_smoke_{uuid.uuid4().hex}"
target_url = urlunsplit(parsed_admin_url._replace(path=f"/{test_database_name}"))
database_created = False
try:
    with psycopg.connect(test_admin_url, autocommit=True) as admin_connection:
        role_flags = admin_connection.execute(
            "SELECT rolsuper, rolcreaterole, rolcreatedb FROM pg_roles WHERE rolname = current_user"
        ).fetchone()
        if not role_flags or role_flags[0] or role_flags[1] or not role_flags[2]:
            raise SystemExit("ROSHAN_POSTGRES_TEST_URL must use a non-superuser role without CREATEROLE and with CREATEDB.")
        existing = admin_connection.execute(
            "SELECT 1 FROM pg_database WHERE datname = %s", (test_database_name,)
        ).fetchone()
        if existing:
            raise SystemExit("Generated PostgreSQL smoke database unexpectedly already exists; refusing to continue.")
        admin_connection.execute(
            sql.SQL("CREATE DATABASE {}").format(sql.Identifier(test_database_name))
        )
        database_created = True
except psycopg.Error as error:
    raise SystemExit(f"Cannot create isolated PostgreSQL smoke database ({type(error).__name__}).") from None

def cleanup_test_database():
    if not database_created:
        return
    try:
        with psycopg.connect(test_admin_url, autocommit=True) as admin_connection:
            admin_connection.execute(
                "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = %s AND pid <> pg_backend_pid()",
                (test_database_name,),
            )
            admin_connection.execute(
                sql.SQL("DROP DATABASE IF EXISTS {}").format(sql.Identifier(test_database_name))
            )
    except psycopg.Error as error:
        print(f"WARNING: isolated database cleanup failed ({type(error).__name__}); database: {test_database_name}")

atexit.register(cleanup_test_database)
os.environ["DATABASE_URL"] = target_url

import django  # noqa: E402

django.setup()

from django.core.management import call_command  # noqa: E402
from django.conf import settings  # noqa: E402
from django.db import connection  # noqa: E402
from django.core.servers.basehttp import ThreadedWSGIServer, WSGIRequestHandler  # noqa: E402
from django.core.wsgi import get_wsgi_application  # noqa: E402
from django.test import override_settings  # noqa: E402
from rest_framework.test import APIClient  # noqa: E402

from apps.accounts.models import User  # noqa: E402

if settings.FIREBASE_PROJECT_ID != PROJECT_ID:
    raise SystemExit("Backend Firebase project does not match the emulator project.")
if settings.FIREBASE_AUTH_EMULATOR_HOST != EMULATOR_HOST:
    raise SystemExit("Backend Firebase Auth Emulator host does not match the local emulator.")
if connection.settings_dict["ENGINE"] != "django.db.backends.postgresql":
    raise SystemExit("Firebase auth smoke requires PostgreSQL; refusing another engine.")
if connection.settings_dict["NAME"] != test_database_name or not test_database_name.startswith(
    "roshan_khet_auth_smoke_"
):
    raise SystemExit("Firebase auth smoke database isolation preflight failed.")
connection.ensure_connection()
with connection.cursor() as cursor:
    cursor.execute("SELECT current_database()")
    if cursor.fetchone()[0] != test_database_name:
        raise SystemExit("Connected PostgreSQL database did not match the isolated test database.")


BASE_URL = f"http://{EMULATOR_HOST}/identitytoolkit.googleapis.com/v1"


def emulator_request(endpoint, payload):
    url = f"{BASE_URL}/{endpoint}?key={API_KEY}"
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=10) as result:
            return json.loads(result.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        body = json.loads(error.read().decode("utf-8"))
        message = body.get("error", {}).get("message", "emulator request failed")
        return {"_error": message, "_status": error.code}


def action_code(email, request_type):
    url = f"http://{EMULATOR_HOST}/emulator/v1/projects/{PROJECT_ID}/oobCodes"
    with urllib.request.urlopen(url, timeout=10) as result:
        codes = json.loads(result.read().decode("utf-8")).get("oobCodes", [])
    matches = [
        item for item in codes
        if item.get("email", "").lower() == email.lower()
        and item.get("requestType") == request_type
    ]
    return matches[-1].get("oobCode") if matches else None


def require(condition, label):
    if not condition:
        raise AssertionError(label)
    print(f"PASS {label}")


def sign_up(email, password):
    result = emulator_request(
        "accounts:signUp",
        {"email": email, "password": password, "returnSecureToken": True},
    )
    require("idToken" in result and "localId" in result, "Firebase emulator signup")
    return result


def bearer_client(id_token):
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {id_token}")
    return client


def onboard(id_token, name, role):
    client = bearer_client(id_token)
    result = client.post(
        "/api/accounts/onboard/",
        {"full_name": name, "role": role},
        format="json",
    )
    if result.status_code != 201:
        print(f"Onboarding API rejected emulator token: {result.data}")
    require(result.status_code == 201, f"Django onboarding as {role}")
    return client, result.data


call_command("migrate", interactive=False, verbosity=0)
settings.ALLOWED_HOSTS = [*settings.ALLOWED_HOSTS, "testserver"]

http_port = int(os.environ.get("ROSHAN_AUTH_SMOKE_HTTP_PORT", "0"))
if not 0 <= http_port <= 65535:
    raise SystemExit("ROSHAN_AUTH_SMOKE_HTTP_PORT must be a valid TCP port.")
http_server = ThreadedWSGIServer(
    ("127.0.0.1", http_port), WSGIRequestHandler, allow_reuse_address=True
)
http_server.set_app(get_wsgi_application())
http_thread = threading.Thread(target=http_server.serve_forever, daemon=True)
http_thread.start()
api_base_url = f"http://127.0.0.1:{http_server.server_port}/api/"

admin_web_dir = workspace_root / "admin-web"
web_smoke_env = os.environ.copy()
web_smoke_env["ROSHAN_API_BASE_URL"] = api_base_url
web_smoke_env["FIREBASE_PROJECT_ID"] = PROJECT_ID
web_smoke_env["FIREBASE_AUTH_EMULATOR_HOST"] = EMULATOR_HOST
subprocess.run(
    ["node", "test/firebase_emulator_smoke.mjs"],
    cwd=admin_web_dir,
    env=web_smoke_env,
    check=True,
)
web_sdk_buyer = User.objects.filter(
    email__startswith="admin-web-sdk-", role=User.Role.BUYER
).first()
require(
    web_sdk_buyer is not None and bool(web_sdk_buyer.firebase_uid),
    "Web SDK user persisted with Firebase UID in isolated database",
)

password = "Emulator-Only-Password-123!"
email_suffix = uuid.uuid4().hex[:10]
farmer_email = f"farmer-{email_suffix}@example.test"
buyer_email = f"buyer-{email_suffix}@example.test"
other_farmer_email = f"other-farmer-{email_suffix}@example.test"
admin_email = f"admin-{email_suffix}@example.test"
super_email = f"super-{email_suffix}@example.test"

farmer_auth = sign_up(farmer_email, password)
duplicate = emulator_request(
    "accounts:signUp",
    {"email": farmer_email, "password": password, "returnSecureToken": True},
)
require(duplicate.get("_status") == 400, "duplicate Firebase registration rejected")

verification = emulator_request(
    "accounts:sendOobCode",
    {"requestType": "VERIFY_EMAIL", "idToken": farmer_auth["idToken"]},
)
verification_code = action_code(farmer_email, "VERIFY_EMAIL")
require(verification_code is not None, "verification action generated by emulator")
verified = emulator_request("accounts:update", {"oobCode": verification_code})
require(verified.get("emailVerified") is True, "emulator email verification action applied")
farmer_auth = emulator_request(
    "accounts:signInWithPassword",
    {"email": farmer_email, "password": password, "returnSecureToken": True},
)
require("idToken" in farmer_auth and farmer_auth.get("registered") is True, "verified farmer login")
from common.authentication import _firebase_app
from firebase_admin import auth as firebase_admin_auth

try:
    firebase_admin_auth.verify_id_token(
        farmer_auth["idToken"], app=_firebase_app(), check_revoked=False
    )
except Exception as error:
    print(f"Firebase Admin SDK emulator verification diagnostic: {type(error).__name__}: {error}")

invalid_login = emulator_request(
    "accounts:signInWithPassword",
    {"email": farmer_email, "password": "wrong-password", "returnSecureToken": True},
)
require(invalid_login.get("_status") == 400, "incorrect password rejected")

farmer_client, farmer_profile = onboard(farmer_auth["idToken"], "Test Farmer", "FARMER")
farmer = User.objects.get(firebase_uid=farmer_auth["localId"])
require(farmer_profile["role"] == "FARMER", "Firebase UID mapped to farmer database row")
require(farmer.email_verified is True, "verified email state mapped to backend")
require(farmer_client.get("/api/accounts/me/").status_code == 200, "Firebase bearer token accepted by Django")

buyer_auth = sign_up(buyer_email, password)
buyer_auth = emulator_request(
    "accounts:signInWithPassword",
    {"email": buyer_email, "password": password, "returnSecureToken": True},
)
require("idToken" in buyer_auth, "buyer login")
buyer_client, buyer_profile = onboard(buyer_auth["idToken"], "Test Buyer", "BUYER")
buyer = User.objects.get(firebase_uid=buyer_auth["localId"])
require(buyer_profile["role"] == "BUYER" and buyer.firebase_uid == buyer_auth["localId"], "buyer UID and role mapped")

other_auth = sign_up(other_farmer_email, password)
other_client, _ = onboard(other_auth["idToken"], "Other Farmer", "FARMER")

farm = farmer_client.post(
    "/api/farms/",
    {"name": "Private Test Farm", "area": "2.50", "district": "Test", "province": "Punjab"},
    format="json",
)
require(farm.status_code == 201, "farmer creates owned resource")
farm_id = farm.data["public_id"]
require(other_client.get(f"/api/farms/{farm_id}/").status_code == 404, "cross-farmer resource access denied")
require(buyer_client.get(f"/api/farms/{farm_id}/").status_code == 403, "buyer cannot read farmer-only resource")
require(buyer_client.patch(f"/api/farms/{farm_id}/", {"name": "tamper"}, format="json").status_code == 403, "buyer cannot modify farmer resource")
require(farmer_client.get("/api/admin/users/").status_code == 403, "farmer cannot access admin endpoint")

admin_auth = sign_up(admin_email, password)
admin_auth = emulator_request(
    "accounts:signInWithPassword",
    {"email": admin_email, "password": password, "returnSecureToken": True},
)
require("idToken" in admin_auth, "authorized admin Firebase login")
admin = User.objects.create_user(
    email=admin_email,
    firebase_uid=admin_auth["localId"],
    full_name="Test Admin",
    role=User.Role.ADMIN,
    is_staff=True,
)
admin_client = bearer_client(admin_auth["idToken"])
admin_login = admin_client.post(
    "/api/accounts/firebase-auth/", {"id_token": admin_auth["idToken"]}, format="json"
)
require(admin_login.status_code == 200, "authorized admin login")
require("sessionid" not in admin_client.cookies, "admin login creates no Django session cookie")
require(admin_client.get("/api/admin/users/").status_code == 200, "admin bearer token authorizes admin API")
require(admin_client.post(f"/api/admin/users/{admin.public_id}/demote-admin/", {"new_role": "FARMER"}, format="json").status_code == 403, "ordinary admin denied super-admin-only operation")

super_auth = sign_up(super_email, password)
User.objects.create_user(
    email=super_email,
    firebase_uid=super_auth["localId"],
    full_name="Test Super Admin",
    role=User.Role.SUPER_ADMIN,
    is_staff=True,
    is_superuser=True,
)
super_client = bearer_client(super_auth["idToken"])
require(super_client.get("/api/admin/users/").status_code == 200, "super-admin bearer token authorizes admin API")

farmer.is_active = False
farmer.save(update_fields=("is_active",))
require(farmer_client.get("/api/accounts/me/").status_code == 401, "disabled backend account rejected")
farmer.is_active = True
farmer.save(update_fields=("is_active",))

require(APIClient().get("/api/accounts/me/").status_code == 401, "missing bearer token rejected")
malformed = APIClient()
malformed.credentials(HTTP_AUTHORIZATION="Bearer malformed-token")
require(malformed.get("/api/accounts/me/").status_code == 401, "malformed bearer token rejected")

refresh = urllib.request.Request(
    f"http://{EMULATOR_HOST}/securetoken.googleapis.com/v1/token?key={API_KEY}",
    data=urllib.parse.urlencode(
        {"grant_type": "refresh_token", "refresh_token": farmer_auth["refreshToken"]}
    ).encode("utf-8"),
    headers={"Content-Type": "application/x-www-form-urlencoded"},
    method="POST",
)
with urllib.request.urlopen(refresh, timeout=10) as response:
    refreshed = json.loads(response.read().decode("utf-8"))
require("id_token" in refreshed, "Firebase emulator refresh token exchanged")
require(bearer_client(refreshed["id_token"]).get("/api/accounts/me/").status_code == 200, "refreshed token accepted by Django")

reset_request = emulator_request(
    "accounts:sendOobCode", {"requestType": "PASSWORD_RESET", "email": farmer_email}
)
reset_code = action_code(farmer_email, "PASSWORD_RESET")
require(reset_code is not None, "password reset action generated by emulator")
reset = emulator_request(
    "accounts:resetPassword",
    {"oobCode": reset_code, "newPassword": "Emulator-Reset-Password-456!"},
)
require(reset.get("email") == farmer_email, "emulator password reset action applied")
reset_login = emulator_request(
    "accounts:signInWithPassword",
    {"email": farmer_email, "password": "Emulator-Reset-Password-456!", "returnSecureToken": True},
)
require("idToken" in reset_login, "sign-in succeeds with reset password")

with override_settings(FIREBASE_CHECK_REVOKED=True):
    from firebase_admin import auth as firebase_auth

    app = firebase_admin.get_app()
    time.sleep(2)
    firebase_auth.revoke_refresh_tokens(farmer_auth["localId"], app=app)
    revoked_client = bearer_client(reset_login["idToken"])
    require(revoked_client.get("/api/accounts/me/").status_code == 401, "revoked token rejected by Django")

logout_client = bearer_client(farmer_auth["idToken"])
logout_client.credentials()
require(logout_client.get("/api/accounts/me/").status_code == 401, "cleared client bearer cannot access protected API")

if os.environ.get("ROSHAN_RUN_FLUTTER_WEB_E2E") == "1":
    flutter_bin = os.environ.get("ROSHAN_FLUTTER_BIN", "flutter")
    flutter_args = [
        flutter_bin,
        "drive",
        "--no-pub",
        "--driver=test_driver/integration_test.dart",
        "--target=integration_test/auth_emulator_flow_test.dart",
        "-d",
        "chrome",
        "--driver-port=4444",
        "--headless",
        "--chrome-binary=C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe",
        "--web-browser-flag=--disable-gpu",
        "--web-browser-flag=--disable-gpu-compositing",
        "--web-browser-flag=--disable-software-rasterizer",
        "--web-browser-flag=--disable-features=Vulkan,UseSkiaRenderer",
        "--dart-define=FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1",
        "--dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099",
        "--dart-define=FIREBASE_PROJECT_ID=demo-roshankhet",
        "--dart-define=FIREBASE_AUTH_EMULATOR_REQUIRED=true",
        f"--dart-define=API_BASE_URL={api_base_url}",
    ]
    if os.name == "nt" and flutter_bin.lower().endswith((".bat", ".cmd")):
        command_line = subprocess.list2cmdline(flutter_args)
        flutter_args = [os.environ.get("COMSPEC", "cmd.exe"), "/d", "/c", command_line]
    subprocess.run(
        flutter_args,
        cwd=workspace_root / "mobile",
        env=os.environ.copy(),
        check=True,
        timeout=900,
    )

if os.environ.get("ROSHAN_RUN_ADMIN_BROWSER_E2E") == "1":
    import shutil
    import tempfile

    web_env = os.environ.copy()
    web_env.update(
        {
            "VITE_FIREBASE_AUTH_EMULATOR_HOST": "127.0.0.1",
            "VITE_FIREBASE_AUTH_EMULATOR_PORT": "9099",
            "VITE_FIREBASE_PROJECT_ID": PROJECT_ID,
            "VITE_API_BASE_URL": api_base_url.rstrip("/"),
        }
    )
    npm = shutil.which("npm.cmd") or shutil.which("npm")
    if not npm:
        raise SystemExit("npm is required for the local Admin Web browser test.")
    vite = subprocess.Popen(
        [npm, "run", "dev", "--", "--host", "127.0.0.1", "--port", "5173", "--strictPort"],
        cwd=admin_web_dir,
        env=web_env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    profile = Path(tempfile.gettempdir()) / f"roshan-khet-p16-chrome-{uuid.uuid4().hex}"
    webdriver_url = "http://127.0.0.1:4444"
    session_id = None

    def webdriver(method, path, payload=None):
        request = urllib.request.Request(
            f"{webdriver_url}{path}",
            data=json.dumps(payload).encode("utf-8") if payload is not None else None,
            headers={"Content-Type": "application/json"},
            method=method,
        )
        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                return json.loads(response.read().decode("utf-8"))
        except urllib.error.HTTPError as error:
            try:
                message = json.loads(error.read().decode("utf-8")).get("value", {}).get("message", "")
            except (ValueError, AttributeError):
                message = ""
            raise RuntimeError(
                f"ChromeDriver {method} {path} returned HTTP {error.code}: {message[:240]}"
            ) from None

    def browser_check(condition, label):
        require(condition, label)

    def browser_wait(script, expected=True, timeout=20):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            result = webdriver(
                "POST",
                f"/session/{session_id}/execute/sync",
                {"script": script, "args": []},
            ).get("value")
            if result == expected:
                return True
            time.sleep(0.25)
        return False

    def browser_element(selector):
        result = webdriver(
            "POST",
            f"/session/{session_id}/element",
            {"using": "css selector", "value": selector},
        )
        return result.get("value", {}).get("element-6066-11e4-a52e-4f735466cecf")

    def browser_type(selector, value):
        element_id = browser_element(selector)
        if not element_id:
            raise AssertionError(f"Expected Admin Web input {selector} was absent.")
        webdriver(
            "POST",
            f"/session/{session_id}/element/{element_id}/value",
            {"text": value, "value": list(value)},
        )

    def browser_click(selector):
        element_id = browser_element(selector)
        if not element_id:
            raise AssertionError(f"Expected Admin Web control {selector} was absent.")
        webdriver("POST", f"/session/{session_id}/element/{element_id}/click", {})

    def browser_login(email, login_password):
        browser_type('input[type="email"]', email)
        browser_type('input[type="password"]', login_password)
        browser_click('button[type="submit"]')

    def create_browser_session():
        result = webdriver(
            "POST",
            "/session",
            {
                "capabilities": {
                    "alwaysMatch": {
                        "browserName": "chrome",
                        "goog:chromeOptions": {
                            "binary": r"C:\Program Files\Google\Chrome\Application\chrome.exe",
                            "args": [
                                "--headless",
                                "--no-sandbox",
                                "--disable-gpu",
                                "--disable-gpu-compositing",
                                "--disable-software-rasterizer",
                                "--disable-features=Vulkan,UseSkiaRenderer",
                                "--no-first-run",
                                "--no-default-browser-check",
                                f"--user-data-dir={profile}",
                            ],
                        },
                    }
                }
            },
        )
        return result["value"]["sessionId"]

    try:
        deadline = time.monotonic() + 30
        while time.monotonic() < deadline:
            if vite.poll() is not None:
                raise RuntimeError("Admin Web dev server exited before becoming healthy.")
            try:
                urllib.request.urlopen("http://127.0.0.1:5173", timeout=2).close()
                break
            except OSError:
                time.sleep(0.25)
        else:
            raise RuntimeError("Admin Web dev server did not become healthy on loopback.")

        session_id = create_browser_session()
        admin_url = "http://127.0.0.1:5173/"
        webdriver("POST", f"/session/{session_id}/url", {"url": admin_url})
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Admin browser login page loaded")
        webdriver(
            "POST",
            f"/session/{session_id}/execute/sync",
            {
                "script": "localStorage.setItem('admin_user', JSON.stringify({role:'ADMIN',is_staff:true,email:'forged@example.test'})); location.reload();",
                "args": [],
            },
        )
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Forged localStorage admin role rejected")
        browser_check(not browser_wait("return !!document.querySelector('button[title=Logout]')"), "Forged role does not expose protected console")

        browser_login(admin_email, password)
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Authorized Admin browser login")
        webdriver("POST", f"/session/{session_id}/refresh", {})
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Admin session restored after page refresh")

        tab = webdriver("POST", f"/session/{session_id}/window/new", {"type": "tab"})["value"]["handle"]
        webdriver("POST", f"/session/{session_id}/window", {"handle": tab})
        webdriver("POST", f"/session/{session_id}/url", {"url": admin_url})
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Admin session restored in second tab")
        handles = webdriver("GET", f"/session/{session_id}/window/handles")["value"]
        original_tab = next(handle for handle in handles if handle != tab)
        webdriver("DELETE", f"/session/{session_id}/window", {})
        webdriver("POST", f"/session/{session_id}/window", {"handle": original_tab})

        webdriver("DELETE", f"/session/{session_id}")
        session_id = create_browser_session()
        webdriver("POST", f"/session/{session_id}/url", {"url": admin_url})
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Admin Firebase session restored after browser restart")

        browser_click('button[title="Logout"]')
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Admin logout returns browser to login")
        browser_login(buyer_email, password)
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Buyer account rejected by Admin Web")
        browser_check(not browser_wait("return !!document.querySelector('button[title=Logout]')"), "Unauthorized user cannot access protected console")

        browser_login(admin_email, password)
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Admin can switch back to authorized account")
        admin.is_active = False
        admin.save(update_fields=("is_active",))
        webdriver("POST", f"/session/{session_id}/refresh", {})
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Disabled Admin backend role rejected after refresh")
        admin.is_active = True
        admin.save(update_fields=("is_active",))

        webdriver("POST", f"/session/{session_id}/refresh", {})
        browser_check(browser_wait("return !!document.querySelector('button[title=Logout]')"), "Admin session recovers after backend role re-enabled")
        http_server.shutdown()
        http_thread.join(timeout=5)
        http_server.server_close()
        browser_click('button[title="Logout"]')
        browser_check(browser_wait("return !!document.querySelector('input[type=email]')"), "Logout clears Firebase browser session when backend is unavailable")
        webdriver("POST", f"/session/{session_id}/back", {})
        browser_check(not browser_wait("return !!document.querySelector('button[title=Logout]')"), "Browser Back after logout does not expose protected console")
    finally:
        if session_id:
            try:
                webdriver("DELETE", f"/session/{session_id}")
            except Exception:
                pass
        vite.terminate()
        try:
            vite.wait(timeout=10)
        except subprocess.TimeoutExpired:
            vite.kill()
        shutil.rmtree(profile, ignore_errors=True)

from django.db import connections  # noqa: E402

connections.close_all()
http_server.shutdown()
http_thread.join(timeout=5)
http_server.server_close()
print("Firebase Auth Emulator integration completed against isolated PostgreSQL data.")

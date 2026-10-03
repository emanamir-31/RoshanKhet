"""Generate RoshanKhet API connectivity inventories from runtime Django routes and client source."""
from __future__ import annotations

import csv
import inspect
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT / "backend"
OUT = ROOT / "docs" / "api-audit"
OUT.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(BACKEND))
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")

import django  # noqa: E402

django.setup()

from django.urls import URLPattern, URLResolver, get_resolver  # noqa: E402


def clean_route(route: str) -> str:
    route = route.replace("^", "").replace("$", "")
    route = re.sub(r"\(\?P<([^>]+)>[^)]+\)", r"<\1>", route)
    route = route.replace("\\Z", "")
    return "/" + route.lstrip("/")


def norm(route: str) -> str:
    route = route.split("?", 1)[0]
    route = re.sub(r"\$\{buildParams\([^}]*\)\}", "", route)
    route = re.sub(r"\$\{[^}]+\}", "<id>", route)
    route = re.sub(r"\$[A-Za-z_][A-Za-z0-9_]*", "<id>", route)
    route = re.sub(r"<(?:(?:uuid|int|str|slug):)?[^>]+>", "<id>", route)
    route = re.sub(r"//+", "/", route)
    return route.rstrip("/") + "/"


def serializer_info(view_cls):
    serializer = getattr(view_cls, "serializer_class", None)
    if not serializer:
        return "", "", ""
    fields = getattr(getattr(serializer, "Meta", None), "fields", ())
    readonly = set(getattr(getattr(serializer, "Meta", None), "read_only_fields", ()))
    request = [str(x) for x in fields if str(x) not in readonly]
    response = [str(x) for x in fields]
    return serializer.__name__, "; ".join(request), "; ".join(response)


def walk(patterns, prefix=""):
    for item in patterns:
        route = prefix + str(item.pattern)
        if isinstance(item, URLResolver):
            yield from walk(item.url_patterns, route)
            continue
        if not isinstance(item, URLPattern) or not route.startswith("api/") or "format" in route:
            continue
        callback = item.callback
        view_cls = getattr(callback, "cls", None) or getattr(callback, "view_class", None)
        if not view_cls:
            continue
        actions = getattr(callback, "actions", None)
        if actions:
            methods = sorted(k.upper() for k in actions if k not in {"head", "options"})
        else:
            methods = [m.upper() for m in ("get", "post", "put", "patch", "delete") if hasattr(view_cls, m)]
        serializer, request_fields, response_fields = serializer_info(view_cls)
        auth = "; ".join(x.__name__ for x in getattr(view_cls, "authentication_classes", ())) or "Project DRF defaults"
        permissions = "; ".join(x.__name__ for x in getattr(view_cls, "permission_classes", ())) or "Project DRF defaults"
        module = view_cls.__module__
        source = inspect.getsource(view_cls)
        models = sorted(set(re.findall(r"\b([A-Z][A-Za-z0-9_]+)\.objects\b", source)))
        provider = ""
        lower = source.lower()
        if "openmeteo" in lower or "weather" in module:
            provider = "Open-Meteo/cache" if "weather" in module else ""
        if "classifier" in lower or "disease_detection" in module:
            provider = "Development disease classifier"
        if "payment" in module:
            provider = "Configured payment provider (development mock by default)"
        if "firebase" in lower or "accounts" in module:
            provider = "Firebase Authentication" if "accounts" in module else provider
        for method in methods:
            yield {
                "method": method,
                "route": clean_route(route),
                "module": module,
                "view": view_cls.__name__,
                "serializer": serializer or "Dynamic/manual",
                "authentication": auth,
                "permissions": permissions,
                "request_fields": request_fields or "Inspect handler/manual serializer",
                "response_fields": response_fields or "Inspect handler/manual serializer",
                "models": "; ".join(models) or "Inspect service/queryset",
                "external_provider": provider or "None",
                "status": "UNUSED",
                "notes": "No discovered Flutter/React caller",
            }


endpoints = []
seen_endpoints = set()
for endpoint in walk(get_resolver().url_patterns):
    key = (endpoint["method"], norm(endpoint["route"]))
    if key not in seen_endpoints:
        seen_endpoints.add(key)
        endpoints.append(endpoint)


def source_calls(platform: str, base: Path, patterns):
    rows = []
    for path in sorted(base.rglob("*")):
        if path.suffix not in {".dart", ".js", ".jsx"}:
            continue
        text = path.read_text(encoding="utf-8")
        for regex in patterns:
            for match in regex.finditer(text):
                method, route = match.group("method").upper(), match.group("route")
                if platform == "React" and not route.startswith("/"):
                    continue
                route = route if route.startswith("/") else "/api/" + route
                if platform == "React":
                    route = "/api" + route
                matched = [e for e in endpoints if norm(e["route"]) == norm(route)]
                exact = [e for e in matched if e["method"] == method]
                status = "CONNECTED" if exact else "BROKEN"
                notes = "Matched Django route and HTTP method" if exact else (
                    "Django route exists but does not allow this HTTP method" if matched else "No matching Django route"
                )
                if "/payments/initiate" in route:
                    status, notes = "PARTIAL", "Backend persists payment; provider is a development mock by default"
                line = text.count("\n", 0, match.start()) + 1
                body = text[match.end(): text.find("\n", match.end())]
                before = text[max(0, match.start() - 1200):match.start()]
                if platform == "React":
                    names = re.findall(r"\b([A-Za-z_$][\w$]*)\s*:\s*async\s*\([^)]*\)\s*=>", before)
                else:
                    names = re.findall(r"\b(?:Future(?:<[^\n{]+>)?)\s+([A-Za-z_$][\w$]*)\s*\(", before)
                service_method = names[-1] if names else "source call"
                rows.append({
                    "platform": platform,
                    "source_file": path.relative_to(ROOT).as_posix(),
                    "line": line,
                    "feature": path.stem,
                    "service_method": service_method,
                    "method": method,
                    "frontend_route": route,
                    "request": body.strip()[:300] or "Inspect enclosing method",
                    "expected_response": "Inspect enclosing method/UI consumer",
                    "backend_endpoint": exact[0]["route"] if exact else (matched[0]["route"] if matched else "NONE"),
                    "authentication": "Shared ApiClient Firebase bearer interceptor",
                    "status": status,
                    "notes": notes,
                })
                for endpoint in exact:
                    endpoint["status"] = status
                    endpoint["notes"] = f"Called by {path.relative_to(ROOT).as_posix()}:{line}"
    return rows


mobile_patterns = [
    re.compile(r"\.(?P<method>get|post|put|patch|delete)\(\s*['\"](?P<route>[^'\"]+)"),
]
react_patterns = [
    re.compile(r"\bapi\.(?P<method>get|post|put|patch|delete)\(\s*[`'\"](?P<route>[^`'\"]+)"),
]
mobile = source_calls("Flutter", ROOT / "mobile" / "lib", mobile_patterns)
admin = source_calls("React", ROOT / "admin-web" / "src", react_patterns)


def mark_unused_client_methods(rows, base):
    files = [p for p in base.rglob("*") if p.suffix in {".dart", ".js", ".jsx"}]
    cache = {p.relative_to(ROOT).as_posix(): p.read_text(encoding="utf-8") for p in files}
    for row in rows:
        method = row["service_method"]
        if method == "source call" or method.startswith("_"):
            continue
        used = any(
            re.search(rf"\b{re.escape(method)}\s*\(", text)
            for name, text in cache.items()
            if name != row["source_file"]
        )
        if not used:
            row["status"] = "UNUSED"
            row["notes"] = "Client method exists but no UI/component caller was discovered"


mark_unused_client_methods(mobile, ROOT / "mobile" / "lib")
mark_unused_client_methods(admin, ROOT / "admin-web" / "src")

# WeatherService deliberately centralizes three concrete calls behind one private
# endpoint parameter. Expand those public methods so the map reflects each route.
for row in list(mobile):
    if row["frontend_route"] == "/api/weather/$endpoint/":
        mobile.remove(row)
        for endpoint_name in ("current", "forecast", "alerts"):
            concrete = dict(row)
            concrete["service_method"] = f"get{endpoint_name.title()}"
            concrete["frontend_route"] = f"/api/weather/{endpoint_name}/"
            concrete["backend_endpoint"] = f"/api/weather/{endpoint_name}/"
            concrete["status"] = "CONNECTED"
            concrete["notes"] = "Concrete wrapper uses the shared WeatherService request method"
            mobile.append(concrete)

# Recompute backend connectivity from client methods that have an actual UI or
# controller caller. Exported but unused client methods do not prove a flow.
for endpoint in endpoints:
    endpoint["status"] = "UNUSED"
    endpoint["notes"] = "No discovered Flutter/React UI caller"
for row in mobile + admin:
    if row["status"] == "UNUSED":
        continue
    for endpoint in endpoints:
        if endpoint["method"] == row["method"] and norm(endpoint["route"]) == norm(row["frontend_route"]):
            endpoint["status"] = row["status"]
            endpoint["notes"] = f"Called by {row['source_file']}:{row['line']} via {row['service_method']}"

# Explicit architecture classifications that span more than a single URL.
for endpoint in endpoints:
    if endpoint["route"].startswith("/api/payments/") and endpoint["status"] == "CONNECTED":
        endpoint["status"] = "PARTIAL"
        endpoint["notes"] += "; payment provider is a development mock by default"
    elif "/api/notifications/devices/" in endpoint["route"]:
        endpoint["status"] = "PARTIAL"
        endpoint["notes"] = "Device registration exists; server-side FCM delivery is incomplete"


def write_csv(name, rows, fields):
    with (OUT / name).open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


write_csv("endpoint-inventory.csv", endpoints, list(endpoints[0]))
fields = list(mobile[0]) if mobile else ["platform", "source_file"]
write_csv("mobile-api-map.csv", mobile, fields)
fields = list(admin[0]) if admin else ["platform", "source_file"]
write_csv("admin-api-map.csv", admin, fields)

from collections import Counter

print({
    "django_endpoints": len(endpoints),
    "flutter_calls": len(mobile),
    "react_calls": len(admin),
    "endpoint_status": dict(Counter(row["status"] for row in endpoints)),
    "flutter_status": dict(Counter(row["status"] for row in mobile)),
    "react_status": dict(Counter(row["status"] for row in admin)),
})

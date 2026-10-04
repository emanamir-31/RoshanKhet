# Roshan Khet — Complete Project Report

**Report date:** 4 October 2026  
**Project type:** Final Year Project (FYP) — smart digital agriculture platform  
**Primary users:** Farmers, agricultural buyers, administrators, and super administrators

## 1. Executive summary

Roshan Khet is a multi-client agriculture platform that combines farm and crop record management, AI-assisted wheat disease detection, live agricultural weather, mandi price intelligence, a moderated marketplace, order/payment workflows, inventory control, farmer community features, notifications, feedback, and an administration console.

The solution has three main application layers:

1. A **Flutter mobile application** for farmer and buyer workflows.
2. A **Django REST Framework backend** that owns business rules, persistence, authorization, integrations, and the API contract.
3. A **React/Vite administration portal** for operations, moderation, analytics, and governance.

The backend is organized into 19 Django domain apps and uses PostgreSQL in normal operation. Firebase Authentication provides client identity. A bundled TensorFlow Lite MobileNetV3 model performs local wheat-disease inference, Open-Meteo supplies weather data, and Punjab AMIS is the intended source for mandi prices. Some external integrations—most importantly production payments and push delivery—still use provider abstractions or development implementations and require production configuration.

## 2. Project objectives

The project addresses the information and market-access problems faced by farmers through one integrated system. Its objectives are to:

- maintain farmer profiles, farms, crops, and agricultural activity records;
- detect supported wheat diseases from leaf images and provide actionable guidance;
- expose current and forecast weather with agricultural risk advisories;
- present current and historical mandi prices and user-defined price alerts;
- connect sellers and buyers through moderated listings, orders, and payments;
- maintain input and harvested-stock inventory with a traceable transaction history;
- provide community discussion, ratings, feedback, and abuse reporting;
- notify users of operational events and configurable alerts; and
- give administrators a controlled dashboard for monitoring and moderation.

## 3. System architecture

```text
Flutter mobile app                 React admin portal
  Farmer + buyer flows               Admin + super-admin flows
          |                                      |
          +---------- Firebase ID token --------+
                             |
                    Django REST API
      authentication • permissions • validation • services
                             |
          +------------------+-------------------+
          |                  |                   |
      PostgreSQL       Media storage       External providers
     domain data       uploaded images     Firebase / Open-Meteo /
                                           AMIS / payment / FCM
                             |
                    Local TFLite model
                   wheat disease inference
```

### 3.1 Backend technology

- Python with Django 5.2+ and Django REST Framework.
- PostgreSQL as the standard database; SQLite is an explicit local/test fallback only.
- Firebase Admin SDK for bearer-token verification.
- `django-filter` for API filtering and `drf-spectacular` for OpenAPI/Swagger documentation.
- Pillow for image validation and LiteRT/TensorFlow Lite for on-server inference.
- Gunicorn-ready WSGI deployment, plus ASGI entry point.
- Configurable CORS, CSRF, throttling, storage, logging, and provider settings.

### 3.2 Mobile technology

- Flutter/Dart with separate farmer and buyer experiences.
- Firebase Authentication, Google Sign-In, and Firebase Messaging packages.
- Dio-based authenticated API client.
- Image picker for disease and listing images.
- Geolocator for foreground weather location.
- Reusable design system for buttons, cards, forms, loaders, errors, empty states, and status chips.

### 3.3 Administration technology

- React 19 with Vite.
- Axios API layer and Firebase integration.
- Responsive console layout with reusable tables, detail drawers, confirmation dialogs, status badges, confidence bars, and statistic cards.
- Vitest and Testing Library for component behavior tests.

## 4. Module-by-module report

### 4.1 Accounts and authentication

**Purpose:** Establish identity, onboarding, role assignment, and protected access.

**Backend:** The custom `User` model stores a public UUID, Firebase UID, name, phone, email-verification state, role, profile image, location, coordinates, and activity timestamps. Supported roles include farmer, buyer, administrator, and super administrator. APIs cover onboarding, the current user, Firebase authentication, admin login/logout, and password-change coordination. Firebase ID tokens are the standard authentication mechanism for protected APIs.

**Mobile:** Login, signup, forgot-password, onboarding, role selection, and profile-completion screens form the entry journey. The authenticated API client attaches Firebase tokens to backend requests.

**Admin:** Admin identity is checked at startup. Only admin/staff roles enter the console. Super-admin-only operations are separated from normal admin permissions.

**Status:** Implemented. Password recovery and identity lifecycle still depend on a correctly configured Firebase project.

### 4.2 Profiles and activity history

**Purpose:** Let users maintain personal/contact/location information and view their platform activity.

**Backend:** `/api/profiles/me/` exposes owner-only profile retrieval/update with profile-image validation. Activity aggregation summarizes diagnoses, listings, purchases, and harvest-related records.

**Mobile:** Profile, edit profile, activity history, settings, help/support, and farm-information screens provide the user interface.

**Status:** Implemented; live media durability depends on production object storage.

### 4.3 Farms

**Purpose:** Store farmer-owned land records and geospatial context.

**Backend:** A farm contains owner, name, area/unit, city, district, province, optional coordinates, and optional boundary JSON. The viewset scopes records to the authenticated owner.

**Mobile:** Farm information is used by the farmer profile and as a fallback location source for weather. When several farms exist, the dashboard requires an explicit weather-farm selection.

**Admin:** Farms and associated crop records are visible in the Farms & Crops area.

**Status:** Core CRUD and ownership controls are implemented.

### 4.4 Crops

**Purpose:** Track planting from planning through harvest or failure.

**Backend:** Crops belong to farms and record type, variety, area, sowing date, expected/actual harvest date, and status (`PLANNED`, `ACTIVE`, `HARVESTED`, or `FAILED`). Filters and database constraints support safe querying and positive-area data.

**Mobile:** Crop data supplies farm context and can be attached to disease scans.

**Admin:** Crop distributions and records are available for operational review.

**Status:** Implemented.

### 4.5 AI disease detection

**Purpose:** Analyze wheat images, identify supported conditions, and preserve diagnosis history.

**Backend workflow:**

1. Accept a multipart image and optional owned crop reference.
2. Validate file type, size, image decode, dimensions, and visual-detail quality.
3. Preprocess the image for the bundled optimized TFLite model.
4. Run the 15-class MobileNetV3 inference provider.
5. Apply class-specific decision thresholds.
6. Return either an accepted prediction or an uncertain result with top candidates.
7. Persist the scan, confidence, severity, model metadata, and decision.

The module exposes analyze, history, and scan-detail endpoints. The disease catalogue connects predictions to symptoms, causes, treatment, prevention, and management guidance.

**Mobile:** The flow includes scan introduction, camera/gallery selection, image preview, analyzing state, diagnosis result, retry/error handling, and diagnosis history.

**Admin:** Administrators can inspect disease activity, predicted labels, confidence, severity, and aggregate statistics.

**Status:** Implemented with a bundled local model. The training manifest reports 80.9% accuracy; this repository integration does not independently reproduce that result because the source dataset is not included. Real field-image performance and native camera behavior require device validation.

### 4.6 Disease recommendations

**Purpose:** Translate a diagnosis into practical agricultural guidance.

**Backend:** `Disease` and one-to-one `DiseaseRecommendation` records store standardized disease codes, descriptions, symptoms, causes, urgency, prevention, management, treatment, and notes. Public endpoints list active diseases and provide slug-based details. Seed tooling loads the deployed model catalogue.

**Status:** Implemented for the supported model classes.

### 4.7 Crop health analytics

**Purpose:** Aggregate repeated disease observations into a crop-level health view.

**Backend:** Crop-health APIs can generate or retrieve a report, return heatmap-oriented data, and provide statistics. A report stores total, healthy, and diseased observations, estimated affected percentage, dominant disease, and risk level.

**Status:** Implemented at the API/domain level; its dedicated end-user visualization coverage is limited compared with core diagnosis screens.

### 4.8 Weather and agricultural advisories

**Purpose:** Give location-specific conditions, forecasts, and farm-relevant risk signals.

**Backend:** Open-Meteo is the default provider. Current weather, 1–14 day forecasts, and derived alerts support coordinates, an owned farm UUID, or profile coordinates. Inputs reject incomplete, non-finite, mixed-alias, and out-of-range coordinate pairs. Cache keys include provider and rounded location; defaults are 10 minutes for current data and 15 minutes for forecasts. Alerts use configurable rain, temperature, and wind thresholds and are agricultural advisories—not official government warnings.

**Mobile:** Device location is preferred, followed by a selected/sole farm and then profile coordinates. The dashboard refreshes based on age, source change, previous failure, app resume, or significant movement. Permission, disabled-service, timeout, fallback, and API states are visible to users.

**Status:** Implemented. Live device permissions, HTTPS web geolocation, and external-provider behavior require environment/device verification.

### 4.9 Mandi prices and market intelligence

**Purpose:** Deliver reliable market-rate discovery and historical comparisons.

**Backend:** The domain models commodities, markets, daily prices, sync state, and user price watches. APIs provide current/latest prices, market history, general history, comparison, commodities, markets, and watch management. The production path is AMIS → scheduled ingestion → PostgreSQL → API; requests do not scrape AMIS live. Ingestion is idempotent, retains a rolling 60-day history, preserves valid data when scraping fails, and can capture genuine last-known prices for missing markets.

**Mobile:** Mandi home, market detail, city comparison, and price-alert interfaces support discovery and percentage-change watches.

**Admin:** The Market Intelligence area shows prices and allows authorized activation/deactivation of records.

**Status:** Application flow is implemented. A scheduler and live AMIS access must be verified in the deployment environment.

### 4.10 Marketplace listings

**Purpose:** Let farmers advertise agricultural goods to buyers under admin moderation.

**Backend:** Listings include seller, category, crop type, description, price, quantity/unit, location, status, moderation metadata, and ordered images. New listings enter `PENDING_APPROVAL`; admins may approve or reject them. Material edits and new images send active listings back for review. Public discovery shows eligible approved records and supports category, crop, location, price, and text filters.

**Mobile:** Farmers can create, preview, monitor, and manage their listings. Buyers browse the marketplace and open listing details.

**Admin:** Pending listings, listing details, approval, rejection, and delisting are available in Marketplace & Orders.

**Status:** Implemented; production image storage must be durable.

### 4.11 Cart, orders, and fulfillment

**Purpose:** Convert listings into consistent, traceable purchases.

**Backend:** Order placement calculates amounts on the server, locks the listing row, and reserves quantity immediately. Status transitions cover placed, confirmed, dispatched, delivered, and cancelled. Cancellation restores reserved stock exactly once. Exhausted listings become sold. Buyer/seller visibility and transition permissions are enforced.

**Mobile:** The buyer flow includes cart storage, checkout, order lists, and order details. Farmer/seller views support relevant order operations.

**Admin:** Orders are visible beside marketplace activity and through dashboard aggregates.

**Status:** Implemented with transactional concurrency safeguards.

### 4.12 Payments and receipts

**Purpose:** Associate payment attempts and outcomes with orders without trusting client-supplied totals.

**Backend:** Payment initiation derives amount from the order. Transactions record currency, provider, unique provider reference, status, failure reason, metadata, and completion time. Multiple failed attempts can be retained, but only one successful settlement is allowed per order. List, detail, receipt, initiation, and callback endpoints are provided.

**Mobile:** Checkout leads to a payment-result experience and preserves partial-failure visibility.

**Admin:** Payment totals and transaction monitoring are available through dashboard and marketplace views.

**Status:** Domain rules and development flow are implemented. The configured mock provider is not suitable for real payments; production requires provider credentials, signed callback verification, and a concrete adapter.

### 4.13 Inventory and stock ledger

**Purpose:** Track farm inputs and harvested goods with an auditable movement history.

**Backend:** Inventory items support seed, fertilizer, harvested wheat, and other categories, along with unit, threshold, storage, batch, harvest, and quality information. Quantity is not freely editable: explicit row-locked stock-in, stock-out, adjustment, harvest, and sale actions create immutable before/after transactions and prevent negative stock. Low-stock notifications fire on threshold entry, reset after replenishment, and may fire again on a later crossing.

**Mobile:** Inventory list and add/manage interfaces expose farmer stock workflows.

**Admin:** Inventory & Stock provides platform-level visibility.

**Status:** Implemented. Financial valuation is not complete because cost-basis fields are not part of the current data model.

### 4.14 Notifications and devices

**Purpose:** Persist user messages and optionally deliver them as push notifications.

**Backend:** Notifications support order, payment, price, disease, inventory, community, weather, and system categories. Users can list/read notifications, mark all read, manage category preferences, and register/deactivate Android, iOS, or web device tokens. Business services persist database notifications before attempting push delivery.

**Mobile:** Notification list and settings screens expose read state and preferences; device-token registration uses the shared API layer.

**Admin:** Administrators can review notification/device information and send scoped broadcasts.

**Status:** Database notifications are implemented. Production FCM delivery requires credentials and final provider configuration; the default provider is local/mock.

### 4.15 Community forum

**Purpose:** Support peer discussion and knowledge sharing.

**Backend:** Posts support title, content, crop/topic metadata, optional validated image, search/filtering, likes, comments, pagination, ownership rules, and soft moderation. Likes are unique per user/post.

**Mobile:** Users can browse forums, create posts, open details, comment, like/unlike, and view visible errors/empty states.

**Admin:** The Community Forum area can inspect posts/comments and activate or deactivate inappropriate content.

**Status:** Implemented.

### 4.16 Ratings, feedback, and abuse reports

**Purpose:** Capture trust signals, product feedback, and moderation cases.

**Backend:** Buyers can rate a counterparty after a delivered order, with duplicate prevention and user summaries. Users can submit private complaints, suggestions, or other feedback and view their history. Typed abuse reports target listings, users, or community posts. Admin workflows move feedback/reports through open, under-review, resolved, or rejected states.

**Mobile:** Feedback submission is directly represented; ratings/report API coverage exists, but UI coverage is less complete than the core commerce flows.

**Admin:** Reports & Feedback supports investigation, review notes, resolution, and rejection.

**Status:** Backend and moderation flow implemented; some end-user UI coverage remains partial.

### 4.17 Administration and role governance

**Purpose:** Provide secure operational control over users and platform content.

**Backend:** Admin APIs cover user listing/detail, suspension/reactivation, listing moderation, report and feedback handling, community moderation, price activation, notification broadcasts, and audit logs. Super admins additionally create, demote, or delete administrators under stricter permissions.

**Admin portal areas:**

- Dashboard
- Users & Roles
- Farms & Crops
- AI Disease Detection
- Marketplace & Orders
- Inventory & Stock
- Mandi Rates & Prices
- Community Forum
- Notifications & Devices
- Reports & Feedback
- Audit Logs
- System Settings

**Status:** Implemented. Live Firebase user-directory reconciliation requires valid credentials and controlled test accounts.

### 4.18 Dashboard and analytics

**Purpose:** Summarize system health and operational trends for administrators.

**Backend:** Endpoints provide overview totals and distributions for users, listings, orders, payments, diseases, mandi rates, community activity, and reports.

**Admin:** Reusable stat cards, tables, badges, confidence indicators, and drill-down navigation present these metrics.

**Status:** Implemented for operational counts/distributions. It is not a full business-intelligence warehouse or predictive analytics system.

### 4.19 Audit, health, and operational support

**Purpose:** Improve traceability and deployment safety.

**Backend:** Admin actions create `AdminAuditLog` entries with actor, action, target, metadata, and timestamp. Request middleware records correlation ID, method, path, status, duration, and public user ID without logging authorization headers. `/api/health/` reports application health and `/api/health/ready/` verifies readiness, including database availability. Swagger, ReDoc, and raw OpenAPI schema endpoints support API inspection.

**Operations:** Deployment documentation covers environment configuration, migration order, PostgreSQL backup/restore, durable media, scheduled market synchronization, and staging load tests.

**Status:** Implemented/documented. Monitoring, restore rehearsal, and representative load testing remain deployment responsibilities.

## 5. Main end-to-end workflows

### Farmer journey

1. Authenticate with Firebase and complete farmer onboarding.
2. Maintain profile, location, farms, and crops.
3. Check dashboard weather and advisories.
4. Scan wheat images and review diagnosis/recommendations/history.
5. Review mandi rates, compare cities, and create price watches.
6. Publish a marketplace listing and wait for approval.
7. Process incoming orders and maintain inventory.
8. Participate in the community and receive notifications.

### Buyer journey

1. Authenticate and complete buyer onboarding.
2. Browse and filter active listings.
3. Add quantities to cart and submit checkout.
4. Pay through the configured provider flow.
5. Track order progress and view details/receipts.
6. Rate completed transactions and report problems.

### Administrator journey

1. Authenticate as admin or super admin.
2. Review dashboard summaries and exceptions.
3. Manage users and roles within permission limits.
4. Approve/reject/delist marketplace content.
5. Inspect disease, farm, crop, inventory, order, payment, and mandi activity.
6. Moderate community content, feedback, and reports.
7. Broadcast notifications and inspect audit history.

## 6. Data and integrity controls

- Public UUIDs reduce exposure of sequential internal database IDs.
- Owner-scoped querysets protect private resources from insecure direct object references.
- Role permissions separate farmer, buyer, admin, and super-admin actions.
- Database transactions and row locks protect listing reservations, cancellations, inventory movements, and payment settlement.
- Server-side pricing prevents clients from choosing payment/order totals.
- Unique constraints prevent duplicate Firebase identities, payment references, likes, and invalid repeated relationships.
- Image uploads are limited and decoded before acceptance.
- Pagination, filtering, and throttling control API workload.
- Production settings reject unsafe debug behavior and development mock selections where configured.

## 7. API organization

All application APIs are rooted under `/api/`:

| Area | Prefix |
|---|---|
| Accounts | `/api/accounts/` |
| Profiles | `/api/profiles/` |
| Farms | `/api/farms/` |
| Crops | `/api/crops/` |
| Disease detection | `/api/disease-detection/` |
| Crop health | `/api/crop-health/` |
| Recommendations | `/api/recommendations/` |
| Market prices | `/api/market-prices/` |
| Marketplace | `/api/marketplace/` |
| Orders | `/api/orders/` |
| Payments | `/api/payments/` |
| Inventory | `/api/inventory/` |
| Weather | `/api/weather/` |
| Notifications | `/api/notifications/` |
| Community | `/api/community/` |
| Feedback/reports/ratings | `/api/feedback/` |
| Administration | `/api/admin/` |
| Dashboard analytics | `/api/dashboard/` |
| Health/readiness | `/api/health/`, `/api/health/ready/` |
| API documentation | `/api/docs/`, `/api/redoc/`, `/api/schema/` |

## 8. Configuration and deployment

### Backend setup summary

1. Create a Python virtual environment and install `backend/requirements.txt`.
2. Copy `backend/.env.example` to `backend/.env` and supply PostgreSQL, Firebase, allowed-host, CORS, CSRF, provider, and secret settings.
3. Run migrations and `python manage.py seed_initial_data`.
4. Start Django locally or Gunicorn in production.
5. Schedule `python manage.py sync_mandi_prices` daily (08:00 Asia/Karachi is recommended).

### Client setup summary

- Admin: install packages in `admin-web`, configure its environment, and use Vite scripts for development/build.
- Mobile: fetch Flutter packages, configure the reachable API base URL and Firebase platform settings, then build for the target platform.

### Production requirements

- TLS termination and correct forwarded-protocol configuration.
- PostgreSQL with managed backups and a tested restore procedure.
- Durable object storage for profiles, disease scans, listing images, and community images.
- Firebase service-account secrets outside source control.
- One trusted scheduler for mandi synchronization.
- A real payment provider and verified callbacks.
- FCM credentials/provider activation for push delivery.
- Monitoring for health/readiness, error rates, database capacity, media, and market-data freshness.

## 9. Testing and quality status

The repository includes backend API/unit/integration tests, PostgreSQL concurrency tests, Flutter widget tests, React component tests, UI/API audit artifacts, and a Locust load-test definition.

Verification performed while preparing this report recorded:

- Backend: **152 passed, 0 failed, 4 skipped** (fresh full run on 4 October 2026).
- React admin: **7 passed, 0 failed** (fresh full run on 4 October 2026).
- Flutter: the fresh runner did not complete in this environment; the latest recorded project audit reports **25 passed, 0 failed**.
- React build and lint completed, with existing warning-level findings.
- Flutter analysis completed with 96 existing warning/info findings and no compilation error.

UI audit coverage must be interpreted carefully: 94 interactive control sites had executed pass evidence, 0 had confirmed failures, and 278 remained not tested. Automated suites mock Firebase/network boundaries where live credentials or services are unavailable. Therefore, the system should not be described as fully end-to-end validated.

## 10. Current limitations and risks

1. **Payments:** Only the provider abstraction and mock/development behavior are complete; real-money processing is not production-ready.
2. **Push notifications:** Database notifications work, but production FCM delivery needs final credentials and deployment verification.
3. **External live verification:** Firebase, Open-Meteo, AMIS, native device location/camera, and media storage require tests in the intended environment.
4. **Load target:** The 500-concurrent-user non-functional target is unverified until Locust runs against representative staging infrastructure.
5. **Disease accuracy:** Model integration is operational, but field accuracy depends on training data quality and real-world device images; uncertain outcomes must remain visible rather than forced into a diagnosis.
6. **UI validation:** A large number of interactive controls still need automated effect tests or recorded manual verification.
7. **Static analysis debt:** Flutter and React contain warning-level cleanup work, including conventions, deprecated APIs, unused code/imports, and effect-dependency guidance.
8. **Inventory reporting:** Quantity flows are strong, but full valuation/profit reporting needs cost-basis and accounting fields.
9. **Outbreak alerting:** Regional aggregation exists, but automated threshold-based disease alert dispatch is not fully enabled.
10. **Recovery/availability:** Backup and recovery are documented but must be rehearsed on the selected hosting platform.

## 11. Recommended completion roadmap

### Priority 1 — production blockers

- Integrate and security-review a real payment provider with signed, idempotent callbacks.
- Configure/test FCM and rotate all deployment secrets.
- Move uploaded media to durable object storage.
- Deploy PostgreSQL, migrations, scheduler, health checks, logging, and backups to staging.

### Priority 2 — live end-to-end validation

- Test farmer, buyer, admin, and super-admin journeys using dedicated Firebase accounts.
- Exercise Android/iOS permissions, camera/gallery, device tokens, location, and resume behavior.
- Verify AMIS synchronization and Open-Meteo behavior under timeouts and partial outages.
- Run the provided 500-user Locust scenario and document p50/p95/p99 latency and error rate.

### Priority 3 — quality and scope improvements

- Convert the remaining high-risk UI controls from “not tested” to evidence-backed pass/fail results.
- Resolve static-analysis warnings and admin bundle-size warnings.
- Expand ratings/reporting interfaces where backend capability exceeds current mobile UI.
- Add cost/valuation fields if profit and inventory-value reporting are required.
- Establish automated regional outbreak thresholds only after agronomic review.

## 12. Conclusion

Roshan Khet is a substantial, modular agriculture platform rather than a single-purpose prototype. Its strongest completed areas are the domain-oriented REST backend, transactional marketplace/order/inventory rules, local disease-model integration, weather workflow, mandi-data pipeline, role-aware administration, and cross-client API connectivity. The main work remaining is production integration and evidence: real payments, live push delivery, deployment-grade storage and monitoring, real-device/external-provider testing, load validation, and broader interactive UI coverage.

With those items completed, the existing architecture provides a sound basis for a deployable farmer-and-buyer ecosystem focused on Pakistan’s agricultural context.

# Roshan Khet backend SRS traceability

Status meanings: **IMPLEMENTED** is covered by repository code and tests; **PARTIAL** has a usable foundation but not the complete production behavior; **EXTERNAL_DEPENDENCY** requires credentials, data, or an artifact outside this repository.

| Requirement | Status | Implementation | Primary tests / evidence |
|---|---|---|---|
| FR-1.1 Authentication | IMPLEMENTED | `common/authentication.py`, `apps/accounts/views.py` | `test_firebase_auth.py` |
| FR-1.2 User onboarding | IMPLEMENTED | Firebase UID transaction-safe onboarding in `apps/accounts/views.py` | `test_firebase_auth.py` |
| FR-1.3 Role-based access | IMPLEMENTED | `common/permissions.py` | `test_p0.py`, `test_firebase_auth.py` |
| FR-1.4 Password/account recovery | EXTERNAL_DEPENDENCY | Firebase Authentication client workflow; Django intentionally issues no credentials | Firebase Console/client integration |
| FR-2.1 Profile management | IMPLEMENTED | `apps/accounts/serializers.py`, `apps/profiles/views.py`; validated profile images | `test_p0.py`, `test_srs_extensions.py` |
| FR-2.2 Activity history | IMPLEMENTED | Scoped diagnosis, listing, purchase, and harvest summaries in `apps/profiles/views.py` | `test_srs_extensions.py` |
| FR-2.3 Contact/location updates | IMPLEMENTED | Protected profile serializer fields and local user model | `test_p0.py` |
| FR-3.1 Wheat image upload | IMPLEMENTED | Multipart scan API and Pillow validation | `test_api.py`, `test_p1.py` |
| FR-3.2 Trained-model classification | EXTERNAL_DEPENDENCY | Extensible inference interface and MobileNetV3 adapter boundary; no model artifact is present | `test_p1.py` verifies development mock contract |
| FR-3.3 Diagnosis/confidence response | IMPLEMENTED | `DiseaseScanSerializer`, disease catalogue relation | `test_p1.py` |
| FR-3.4 Treatment/prevention | IMPLEMENTED | Normalized `DiseaseRecommendation` records | `test_p1.py` |
| FR-3.5 Diagnosis history | IMPLEMENTED | Owner-scoped, filtered scan history | `test_api.py`, `test_p1.py` |
| FR-3.6 Unusable-image rejection | PARTIAL | Real upload/decode/dimension checks; blur/non-plant/wheat screening remains deterministic mock | `test_api.py`, `test_p1.py` |
| FR-4.1 Daily mandi prices | PARTIAL | Idempotent scheduled ingestion exists; live production provider is external | `test_p1.py` |
| FR-4.2 Market comparison | IMPLEMENTED | Current/compare/history APIs | `test_p1.py`, `test_expanded_workflows.py` |
| FR-4.3 Price notifications | IMPLEMENTED | Configurable watch threshold evaluated during ingestion | `test_srs_extensions.py` |
| FR-4.4 Historical trends | IMPLEMENTED | Indexed history endpoint and date filters | `test_p1.py` |
| FR-5.1 Seller listings | IMPLEMENTED | Marketplace models/viewset/images | `test_p2.py` |
| FR-5.2 Listing discovery/filtering | IMPLEMENTED | Category, crop, location, price and search filters; approved visibility | `test_p2.py` |
| FR-5.3 Buyer orders | IMPLEMENTED | Server-priced transactional order placement | `test_p2.py`, `test_expanded_workflows.py` |
| FR-5.4 Order tracking | IMPLEMENTED | Guarded placed/confirmed/dispatched/delivered/cancelled transitions | `test_p2.py` |
| FR-5.5 Listing moderation | IMPLEMENTED | Pending approval, reject/approve, material-edit re-review | `test_p2.py`, `test_p4.py` |
| FR-6.1 Order notifications | IMPLEMENTED | Durable notifications in order service | `test_p3.py` |
| FR-6.2 Market-price notifications | IMPLEMENTED | PriceWatch threshold service | `test_srs_extensions.py` |
| FR-6.3 Disease/outbreak alerts | PARTIAL | Regional evidence aggregation exists; automated thresholded dispatch is not enabled | `apps/disease_detection/services/regional_alerts.py` |
| FR-6.4 Push notifications | EXTERNAL_DEPENDENCY | Device/preference APIs and best-effort provider boundary exist; FCM sender needs credentials/implementation | `test_p3.py` |
| FR-7.1 Community posts/images | IMPLEMENTED | Posts with validated images, search, filters and pagination | `test_p4.py`, `test_srs_extensions.py` |
| FR-7.2 Comments | IMPLEMENTED | Paginated comments with ownership and soft deletion | `test_p4.py` |
| FR-7.3 Likes/moderation | IMPLEMENTED | Unique like/unlike and admin moderation | `test_p4.py` |
| FR-8.1 Transaction ratings | IMPLEMENTED | Delivered-order buyer-only rating and duplicate prevention | `test_p4.py` |
| FR-8.2 Feedback | IMPLEMENTED | Private feedback history and admin status workflow | `test_p4.py` |
| FR-8.3 Abuse reports | IMPLEMENTED | Typed listing/user/post reports and admin review | `test_p4.py` |
| FR-9.1 Payment processing | PARTIAL | Provider abstraction and invariants are implemented; production provider is external | `test_p2.py` |
| FR-9.2 Payment receipt | IMPLEMENTED | Safe successful-payment receipt endpoint | `test_p2.py`, `test_srs_extensions.py` |
| FR-9.3 Transaction history/status | IMPLEMENTED | Owner/admin-scoped transaction detail and dashboard monitoring | `test_p2.py`, `test_p4.py` |
| FR-10.1 Farm input inventory | IMPLEMENTED | Immutable row-locked stock actions | `test_p3.py` |
| FR-10.2 Post-harvest storage | IMPLEMENTED | Storage location/date, batch, explicit quality state/notes | `test_srs_extensions.py` |
| FR-10.3 Inventory alerts | IMPLEMENTED | Threshold-crossing notification state avoids duplicates | `test_p3.py` |
| FR-10.4 Stock/sales reporting | PARTIAL | Inventory quantity/flow summaries and dashboard marketplace totals exist; valuation is omitted without cost data | `test_p3.py` |
| FR-11.1 Listing approval | IMPLEMENTED | Admin moderation API | `test_p2.py`, `test_p4.py` |
| FR-11.2 User management | IMPLEMENTED | Admin list/detail and safe suspend/reactivate | `test_p4.py` |
| FR-11.3 Reports/disputes | IMPLEMENTED | Review/resolve/reject workflows | `test_p4.py` |
| FR-11.4 Analytics dashboard | IMPLEMENTED | User, marketplace, disease, mandi, community and report metrics | `test_api.py`, `test_p4.py` |
| FR-11.5 Financial monitoring | IMPLEMENTED | Admin-only payment aggregates and safe transaction metadata | `test_p4.py` |

## Optional/external services

- Weather endpoints are retained. Their current provider is an explicitly non-live mock.
- Disease inference includes the trained 15-class MobileNetV3Large TFLite artifact, checksum-validated manifest, class thresholds, thread-safe LiteRT provider, persisted decisions, and connected Flutter analyze/history flow. Development retains an explicit mock for isolated tests.
- Mandi ingestion is normalized/idempotent, but the bundled provider returns deterministic development data.
- Payments use a deterministic mock provider until a signed production adapter is supplied.
- Database notifications are durable; real FCM delivery remains an external integration.

## Non-functional requirements

| Requirement | Status | Implementation/tests | Notes |
|---|---|---|---|
| NFR-Security-Authentication | IMPLEMENTED | `common/authentication.py`, `test_firebase_auth.py` | Firebase bearer tokens only; revoked-token verification configurable and enabled by default. |
| NFR-Security-Authorization/IDOR | IMPLEMENTED | Domain querysets/permissions; `test_p0.py` through `test_p4.py` | Private resources are owner/admin scoped. |
| NFR-Database-Transactions | IMPLEMENTED | `test_postgres_concurrency.py` | Verified on PostgreSQL 18 for oversell, cancellation, stock-out and payment settlement. |
| NFR-500 concurrent users | UNVERIFIED | `backend/locustfile.py`, `docs/deployment.md` | Requires representative staging run; no benchmark is claimed. |
| NFR-Disease response near 5s | UNVERIFIED | Provider boundary exists | No real inference artifact/service is available to benchmark. |
| NFR-Low bandwidth | PARTIAL | Pagination, image limits, compact activity summaries | Real network/device testing remains outstanding. |
| NFR-Availability | PARTIAL | Health/readiness endpoints and deployment documentation | Requires deployed monitoring and recovery exercise. |
| NFR-Backups/recovery | DOCUMENTED | `docs/deployment.md` | Restore must be rehearsed in the target hosting environment. |
| NFR-API throttling | IMPLEMENTED | Environment-controlled DRF global/scoped throttles | Production rates must be tuned from observed traffic. |
| NFR-Operational logging | IMPLEMENTED | `common/middleware.py`, settings logging | Correlation ID, method, path, status, duration and public user ID; authorization headers are not logged. |
| NFR-Admin audit trail | IMPLEMENTED | `AdminAuditLog` and admin action hooks | Immutable through Django Admin. |
| NFR-CI/PostgreSQL | IMPLEMENTED | `.github/workflows/backend.yml` | PostgreSQL service runs all tests including concurrency tests. |
| NFR-Media durability | PARTIAL | Configurable Django storage backend | Object-storage provider/configuration is deployment-specific. |

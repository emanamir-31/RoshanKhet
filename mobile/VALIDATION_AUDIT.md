**RoshanKhet validation and logout audit — 2026-11-12**

The audit searched every TextField/TextFormField in mobile/lib, then inspected the submit handlers, service payloads, navigation, and account/farm serializers before implementation. Existing theme files were not changed. No commit or file deletion was made.

**Input inventory and findings**

| Screen / component | Audit finding | Resolution |
| --- | --- | --- |
| Register | Email accepted short local/domain parts; weak 6-character password; no confirmation; name only required; incomplete Firebase error mapping; policy links did nothing. | Central strict email/name/password/mobile validation, confirmation, canonical email/phone, interaction validation and keyboard actions; friendly Firebase errors; policy links explicitly report unavailable documents. Existing busy guard/password toggle retained. |
| Login | Same permissive email; partial error mapping; raw profile/Google errors; unsafe role cast and error-response indexing; unexpected errors could leave loading active. | Canonical email, strict shared email checks; password remains non-empty only; safe role/error parsing, friendly errors, generic recovery and Google busy guard. |
| Forgot password | Shared email was permissive; did not lowercase; no interaction validation/action. | Same email validator/canonicalization and interaction/action settings; existing generic privacy-preserving response retained. |
| Profile completion | Four-province list; arbitrary district/city text; name only required; hidden constructor fields assumed valid; buyer phone differed from supplied phone; no role validation; double submit not guarded; unexpected errors not caught. Farm/business/crop inputs were not persisted. | Seven province/territory groups and dependent district pickers; city heuristic validation; fixed Pakistan; required role; one validated phone for either role; shared name/phone checks; guard/finally recovery. Optional farm name/positive area save through FarmService. Preserved the existing layout, with unsupported business-name/main-crop fields disabled and explicitly marked unavailable so no input is silently discarded. The decorative camera affordance has an availability tooltip. |
| Edit profile | Arbitrary location text, generic/optional phone and weak name check; raw errors. | Shared location component, required name/mobile, canonical phone, fixed Pakistan and friendly errors. |
| Farm information | Arbitrary locations; very large area; loading failure looked like empty data; raw submit errors. | Shared pickers/city, positive area <=1,000,000, error/retry state and generic submit recovery. |
| Create listing | Price allowed zero; quantity/price limits too large; arbitrary locations; raw submit errors; picker could be opened concurrently; Image.file and multipart-from-file were unsuitable for Chrome. | Price/quantity >0 and <=100,000,000, shared location fields, interaction validation, safe errors, guarded picker, eight-photo cap retained, byte thumbnails/uploads. Existing title/type/description/unit required/length checks retained. |
| Checkout | Generic international phone, raw failures, no cart sanity check, long item titles could overflow. | Pakistani phone and canonical payload, quantity/price/identifier checks, wrapping titles and friendly failure/reconciliation messages. Existing submit guard and per-success cart removal retained. |
| Inventory add | Quantity permitted zero/huge values; fixed Column could overflow with keyboard; raw errors. | Positive bounded quantity, scrollable form, interaction validation and friendly errors. |
| Community create post | Only manually checked blank text; fixed Column risked overflow; raw errors. | Form validation (3–180 title, 3–5000 content), scrolling, trimmed payload and safe error recovery. |
| Community comments | Blank guard but no explicit shared length validation; loading failure looked empty. | Shared required/max-5000 check, retained busy guard, retryable comments load error, safe header wrapping. |
| Feedback | Only blank guard; fixed Column risked overflow; raw errors. | Form validation (3–180 subject, 3–5000 message), scrolling, trimmed payload and safe error recovery; existing duplicate-submit protection retained. |
| Price alert | Existing threshold check and selections; raw errors, fixed sheet at risk with keyboard. | Shared bounded decimal validation (0 < percentage <=100), friendly errors, interaction validation and scrolling. |
| Mandi search | Search text, not a submitted record; already trims query for matching. | No required/location validation applied to arbitrary search queries. Friendly fetch failures added. |
| AppTextField | Generic reusable field accepting caller-supplied validator, no separate business form. | No duplicated regex added; existing API retained. |

**Logout diagnosis and fix**

The Profile tile was wired and already attempted stack-clearing navigation. The failure path was the asynchronous sequence: push cleanup and Google sign-out ran before Firebase sign-out, with no error handling in the dialog callback. Push deactivation already swallowed its backend errors, but could wait on synchronization; Google platform/sign-out failures could stop Firebase sign-out altogether. The dialog also used the outer context to dismiss itself.

The dialog now returns a confirmation using its own context, the screen awaits the result, rejects repeated attempts, disables the tile and shows a spinner during sign-out, awaits logout and checks context.mounted before navigation. Firebase sign-out failures show a snackbar. Optional push and Google cleanup cannot block Firebase sign-out indefinitely. Successful Firebase logout clears ApiClient authorization defaults and the singleton cart; Profile state is cleared and pushNamedAndRemoveUntil(RouteNames.login, (_) => false) removes the dashboard stack. ProfileService has no persistent cache or local token/role store to clear. ID tokens are read from the current Firebase user; token/account races and stale push-registration state are guarded.

**Other fixes**

- Replaced raw exception presentation in marketplace, orders, notification, Mandi, disease-history and unexpected analysis failures.
- Added mounted checks to list loaders that could update state after disposal.
- Added retryable loading errors for profile, farm, comments and activity history; dashboard/buyer-home errors now offer retry.
- Notification mark-read actions now guard repeated taps and show failures instead of swallowing them.
- Cart increments have a numeric upper bound.
- Removed the unused Login social-button icon parameter warning.
- API health response parsing no longer assumes a map.
- Django account validation applies on onboarding and PATCH, using existing snake_case fields. Names are 3–50 letters/spaces/allowed punctuation, phone canonicalizes to +923…, country is Pakistan, province/district membership is checked together (including partial updates), and city rules match Flutter.
- Django farm serializer validates location and positive bounded area; city remains optional in the existing farm API, but is validated when supplied. No schema migration is required.
- All form regex live in validators.dart. The previous input_validators.dart is only a compatibility export.

**Files changed or created**

Paths retain this repository's existing Core/Widgets capitalization to work on case-sensitive systems; the new filenames use lowercase_with_underscores.

| File | Reason |
| --- | --- |
| [backend/apps/accounts/serializers.py](../backend/apps/accounts/serializers.py) | Validate names, canonical Pakistani mobiles, required onboarding fields and related locations. |
| [backend/apps/accounts/views.py](../backend/apps/accounts/views.py) | Return a clear 400 when an onboarding phone is already assigned. |
| [backend/apps/farms/serializers.py](../backend/apps/farms/serializers.py) | Validate farm locations and cap positive farm area. |
| [backend/common/pakistan_locations.py](../backend/common/pakistan_locations.py) | Static province/territory-to-district membership shared in policy with Flutter. |
| [backend/common/profile_validation.py](../backend/common/profile_validation.py) | Reusable backend name, phone, city and location checks. |
| [backend/tests/test_firebase_auth.py](../backend/tests/test_firebase_auth.py) | Update auth fixtures to required onboarding fields while preserving Urdu names and rejecting spaced phones. |
| [backend/tests/test_profile_validation.py](../backend/tests/test_profile_validation.py) | Regression cases for serializers, normalization and location membership. |
| [mobile/lib/Auth/LoginScreen.dart](../mobile/lib/Auth/LoginScreen.dart) | Shared errors, normalized email, safe role/null/error handling, field actions and busy guards. |
| [mobile/lib/Auth/Screens/ProfileCompletionScreen.dart](../mobile/lib/Auth/Screens/ProfileCompletionScreen.dart) | Dependent location pickers, required role, shared validation and optional farm persistence. |
| [mobile/lib/Auth/SignupScreen.dart](../mobile/lib/Auth/SignupScreen.dart) | Strong password and confirmation, name validation, auth errors and explicit unavailable policy links. |
| [mobile/lib/Auth/forgot_password_screen.dart](../mobile/lib/Auth/forgot_password_screen.dart) | Canonical email, interaction validation and keyboard action. |
| [mobile/lib/Core/Network/ApiClient.dart](../mobile/lib/Core/Network/ApiClient.dart) | Clear authorization defaults, guard token/account races, handle token errors and malformed health responses. |
| [mobile/lib/Core/Network/AuthServices.dart](../mobile/lib/Core/Network/AuthServices.dart) | Normalize email and make logout robust while clearing cart/session state. |
| [mobile/lib/Core/Network/DeviceTokenService.dart](../mobile/lib/Core/Network/DeviceTokenService.dart) | Avoid unnecessary registration during logout and stale-user token state. |
| [mobile/lib/Core/Network/MarketplaceService.dart](../mobile/lib/Core/Network/MarketplaceService.dart) | Use byte-based multipart photo uploads on mobile and web. |
| [mobile/lib/Core/Validation/input_validators.dart](../mobile/lib/Core/Validation/input_validators.dart) | Compatibility export; keep one validator implementation. |
| [mobile/lib/Core/utils/validators.dart](../mobile/lib/Core/utils/validators.dart) | Central email, password, name, phone, text, number, location and friendly error validation. |
| [mobile/lib/Core/data/pakistan_locations.dart](../mobile/lib/Core/data/pakistan_locations.dart) | Static choices for all seven province/territory groups. |
| [mobile/lib/Core/Widgets/pakistan_location_fields.dart](../mobile/lib/Core/Widgets/pakistan_location_fields.dart) | Reusable dependent province/district pickers, city validation and fixed country. |
| [mobile/lib/Features/Buyer/BuyerHomeScreen.dart](../mobile/lib/Features/Buyer/BuyerHomeScreen.dart) | Guard asynchronous state updates and show retryable load failures. |
| [mobile/lib/Features/Buyer/BuyerMarketplaceScreen.dart](../mobile/lib/Features/Buyer/BuyerMarketplaceScreen.dart) | Friendly load errors and mounted checks. |
| [mobile/lib/Features/Buyer/CartStore.dart](../mobile/lib/Features/Buyer/CartStore.dart) | Bound cart quantity increments. |
| [mobile/lib/Features/Buyer/CheckoutScreen.dart](../mobile/lib/Features/Buyer/CheckoutScreen.dart) | Canonical phone, cart sanity checks, friendly errors and wrapping item titles. |
| [mobile/lib/Features/DiseaseDetection/AnalyzingScreen.dart](../mobile/lib/Features/DiseaseDetection/AnalyzingScreen.dart) | Hide raw unexpected exception text. |
| [mobile/lib/Features/DiseaseDetection/DiagnosisHistoryScreen.dart](../mobile/lib/Features/DiseaseDetection/DiagnosisHistoryScreen.dart) | Friendly history loading errors. |
| [mobile/lib/Features/Feedback/SubmitFeedbackScreen.dart](../mobile/lib/Features/Feedback/SubmitFeedbackScreen.dart) | Inline length/required validation, scrollable form and safe errors. |
| [mobile/lib/Features/Forums/CreatePostScreen.dart](../mobile/lib/Features/Forums/CreatePostScreen.dart) | Inline length/required validation, scrollable form and safe errors. |
| [mobile/lib/Features/Forums/ForumsScreen.dart](../mobile/lib/Features/Forums/ForumsScreen.dart) | Friendly load errors and mounted checks. |
| [mobile/lib/Features/Forums/PostDetailsScreen.dart](../mobile/lib/Features/Forums/PostDetailsScreen.dart) | Shared comment validation, load retry and safer text wrapping. |
| [mobile/lib/Features/Home/dashboard_screen.dart](../mobile/lib/Features/Home/dashboard_screen.dart) | Show retryable dashboard loading errors. |
| [mobile/lib/Features/Inventory/AddInventoryScreen.dart](../mobile/lib/Features/Inventory/AddInventoryScreen.dart) | Positive bounded quantity, scrollable form, interaction validation and safe errors. |
| [mobile/lib/Features/Inventory/InventoryScreen.dart](../mobile/lib/Features/Inventory/InventoryScreen.dart) | Friendly loading errors. |
| [mobile/lib/Features/Mandi/MandiHomeScreen.dart](../mobile/lib/Features/Mandi/MandiHomeScreen.dart) | Friendly loading errors. |
| [mobile/lib/Features/Mandi/MandiMarketDetailScreen.dart](../mobile/lib/Features/Mandi/MandiMarketDetailScreen.dart) | Friendly loading errors. |
| [mobile/lib/Features/Mandi/PriceAlertSheet.dart](../mobile/lib/Features/Mandi/PriceAlertSheet.dart) | Bounded percentage, friendly errors and scrollable keyboard handling. |
| [mobile/lib/Features/Marketplace/CreateListingScreen.dart](../mobile/lib/Features/Marketplace/CreateListingScreen.dart) | Positive bounded price/quantity, location pickers and guarded web-compatible photo selection. |
| [mobile/lib/Features/Marketplace/MarketplaceHomeScreen.dart](../mobile/lib/Features/Marketplace/MarketplaceHomeScreen.dart) | Friendly loading errors. |
| [mobile/lib/Features/Marketplace/MyListingsScreen.dart](../mobile/lib/Features/Marketplace/MyListingsScreen.dart) | Friendly loading errors and mounted checks. |
| [mobile/lib/Features/Notifications/NotificationListScreen.dart](../mobile/lib/Features/Notifications/NotificationListScreen.dart) | Guard read actions and loading lifecycles; show request failures. |
| [mobile/lib/Features/Orders/OrderDetailScreen.dart](../mobile/lib/Features/Orders/OrderDetailScreen.dart) | Friendly cancellation errors. |
| [mobile/lib/Features/Orders/OrdersListScreen.dart](../mobile/lib/Features/Orders/OrdersListScreen.dart) | Friendly load errors and mounted checks. |
| [mobile/lib/Features/Profile/ActivityHistoryScreen.dart](../mobile/lib/Features/Profile/ActivityHistoryScreen.dart) | Distinguish load errors from empty history and provide retry. |
| [mobile/lib/Features/Profile/EditProfileScreen.dart](../mobile/lib/Features/Profile/EditProfileScreen.dart) | Shared name/phone validation, canonical payload and location pickers. |
| [mobile/lib/Features/Profile/FarmInformationScreen.dart](../mobile/lib/Features/Profile/FarmInformationScreen.dart) | Positive bounded area, location pickers and retryable errors. |
| [mobile/lib/Features/Profile/ProfileScreen.dart](../mobile/lib/Features/Profile/ProfileScreen.dart) | Await confirmation/sign-out, handle errors, clear navigation history and show load retry. |
| [mobile/test/ui_controls_test.dart](../mobile/test/ui_controls_test.dart) | Update stricter form expectations and verify logout confirmation/error/navigation behavior. |
| [mobile/test/validators_test.dart](../mobile/test/validators_test.dart) | Cover valid/invalid policy boundaries including all requested examples. |
| [mobile/test/location_fields_test.dart](../mobile/test/location_fields_test.dart) | Verify province resets, district filtering and missing completion role. |
| [mobile/VALIDATION_AUDIT.md](../mobile/VALIDATION_AUDIT.md) | Record audit results, changes, verification limits and manual checks. |

**Verification**

- flutter test: 50 tests passed, including validators, location-reset behavior, missing completion role, logout confirmation/cancel/error/stack removal, and existing form/control tests.
- flutter analyze was run. The unused-parameter warning was fixed. The final --no-fatal-infos run has no errors or warnings; legacy style notices remain (mostly existing uppercase filenames, plus existing style/deprecation notices).
- git diff --check: passed.
- Python compileall on changed backend modules and the new backend test file: passed.
- python -m pytest tests/test_profile_validation.py -q: could not run because the installed Python 3.14 has no pytest; no project .venv exists. Backend serializer regression tests were created, but are not claimed to have passed.
- Flutter tests mock HTTP/auth boundaries. No live Firebase/Django end-to-end sign-in/out, Chrome runtime, or Android Gradle build was performed.

**Reported items / deliberate limits**

- No FarmerHomeScreen.dart exists in this checkout. No orphan/duplicate file was deleted.
- Dark mode, additional languages, policy documents and live chat are existing explicitly unavailable features. They remain unavailable; registration policy links now communicate that instead of doing nothing. Actual policy text requires product/legal content.
- Business-name and main-crop persistence needs a backend schema/API feature. Those existing completion fields remain visible but disabled and marked unavailable; implementing their persistence is not included because no supporting schema/API exists, and a migration cannot be verified in this Python environment.
- Existing file naming/style info diagnostics remain to avoid a broad unrelated rename/style migration. New Dart filenames follow lowercase_with_underscores.
- Static locations cover all seven province/territory groups; administrative boundaries can change and this snapshot needs maintenance. Source reference: [Pakistan Bureau of Statistics administrative units](https://www.pbs.gov.pk/gis/). Mobile and backend lists must be updated together.
- City validation follows the requested text heuristic (letters/spaces, length, vowels, repeated-character and keyboard-sequence rejection); it does not prove that a locality exists.

**Manual test checklist**

1. Register: reject e@g.com, abc@x.c and a@b; accept ali.khan@gmail.com (or a new address meeting the same rules). Reject weak/spaced passwords and mismatched confirmation. Reject Ali123/aaaa as names. Accept 03001234567 and +923001234567; reject 12345 and spaced phone notation. Verify show/hide, inline errors and disabled/loaded submit during requests.
2. Login: check wrong credentials, throttling/offline errors and repeated taps. Verify existing accounts only require a non-empty password, not the registration strength rule.
3. Complete profile for both roles: select role, province and district; change province and verify district/city reset. Reject 123/asdfgh/aaaa as city. Confirm Pakistan is fixed. Submit and inspect accounts/onboard/ values: full_name, role, phone, city, district, province, country. Optional farm area must be positive; paired farm name/area should appear under Farm Information.
4. Edit Profile: invalid name/mobile/location cannot save; valid updates survive leaving and reopening. Inspect accounts/me/ PATCH for canonical phone and exact snake_case fields.
5. Logout: Cancel stays signed in. Confirm returns to Login; Android back cannot reopen a dashboard. Log in as a different user and verify profile/role/cart data belongs to that user. Try offline/Google-unavailable logout; optional cleanup must not prevent Firebase logout. A real Firebase sign-out failure must show a snackbar.
6. Listings/farms/inventory: reject blanks, zero/negative/non-numeric/excessive values and overlong text; valid submissions work once. Try selecting more than eight listing photos, cancel/reopen picker and, where available, test Chrome thumbnails/uploads.
7. Checkout: require address and Pakistani mobile; check zero/invalid cart items and long product titles. Tap Place Order repeatedly; only one request sequence should run. On partial/order-payment errors check My Orders before retrying.
8. Community/feedback: reject whitespace/short/overlong text; submit valid text once; ensure keyboard/small screen scrolling works. Comments retain text on failure and offer a comments-load retry.
9. Price alert: reject zero, negative, invalid decimals and percentages over 100. Verify keyboard scrolling and failure/retry messages.
10. Stop backend/network while opening profile, farms, activity, orders, community, marketplace and notifications. Check friendly error/retry behavior, then navigate away during requests; no disposed-state exceptions should occur.

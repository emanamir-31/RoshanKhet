# Wheat relevance validation

## Current implementation

The disease scan pipeline uses Google Gemini's Interactions API to classify an image as `WHEAT`, `NOT_WHEAT`, or `UNCERTAIN`. The existing 15-class TFLite model performs disease inference only after an explicit `WHEAT` result. Gemini does not provide disease predictions or treatment recommendations in this integration.

`GeminiWheatRelevanceValidator` implements the existing `WheatRelevanceValidator` interface. The Grok adapter has been removed. Missing credentials, network failures, API errors, refusals, incomplete output, and invalid responses never become positive wheat results.

## Backend setup

Configure the ignored `backend/.env` file or production secret manager:

```text
WHEAT_VALIDATION_PROVIDER=gemini
GEMINI_API_KEY=your-server-api-key
GEMINI_WHEAT_MODEL=gemini-3.5-flash-lite
GEMINI_WHEAT_TIMEOUT_SECONDS=8
```

Create a key in [Google AI Studio](https://aistudio.google.com/apikey). Its project must be eligible for the selected model and API tier. Restart Django after changing configuration. Keep `GEMINI_API_KEY` on the backend only, never in Flutter, Git, screenshots, or logs. Existing unrelated secrets in the ignored .env file are preserved and not used by the Gemini adapter.

On 6 December 2026, the configured Gemini 3.8 Flash model returned HTTP 503 due to high demand. The validator was switched to Gemini 3.5 Flash-Lite after live HTTP 200 checks correctly identified the repository wheat photo and rejected a non-wheat logo (about 2 seconds per request). These two smoke checks establish service connectivity, not agricultural validation accuracy. Earlier project-eligibility errors were no longer present in these live checks. If a project later returns HTTP 403, check [AI Studio Projects](https://aistudio.google.com/projects) for required verification; no local code change can grant project eligibility.

Gemini 3.5 Flash-Lite offers a free tier subject to eligibility and quotas. Configuring a key does not guarantee free usage when a project is on a paid tier. Free-tier inputs may be used to improve Google products under its terms. `store=false` does not override those terms. The application does not enable billing or fall back to a paid provider.

Set `WHEAT_VALIDATION_PROVIDER=unavailable` to disable external calls while retaining the diagnosis block. The default is `unavailable`; local development is configured for `gemini`. No new Python package is needed: the existing `requests` dependency calls the fixed HTTPS Interactions API endpoint.

## Request behavior

1. Validate the uploaded file and reject images with too little visual detail.
2. Correct orientation, resize to at most 1024 by 1024 while preserving aspect ratio, and re-encode as JPEG without EXIF metadata.
3. Send only image pixels and the fixed wheat-classification prompt to Google Gemini. The preview screen informs users that their photo is sent for this check.
4. Require a completed response containing exactly one structured classification in a final model_output step. Thought content is never treated as the classification.
5. Run local disease inference only for `WHEAT`; apply the local disease confidence/margin policy and resolve recommendations as before.

Requests use `https://generativelanguage.googleapis.com/v1beta/interactions`, the `x-goog-api-key` header, API revision `2026-05-20`, `store=false`, low thinking, a 3-second connect timeout, a configurable read timeout of at most 10 seconds, no redirects, and no automatic retries. Keys, image payloads, provider response text, and exception messages are not logged. Provider data handling follows Google's applicable terms; `store=false` is not a blanket zero-retention guarantee.

## Runtime states

| Vision result | API behavior | Local disease inference |
|---|---|---|
| `WHEAT` | Continue; diagnosis still depends on disease confidence | Runs |
| `NOT_WHEAT` | HTTP 422, `invalid_image`, `NOT_WHEAT` | Skipped |
| `UNCERTAIN` | HTTP 200, `uncertain`, `WHEAT_VALIDATION_UNCERTAIN` | Skipped |
| Missing key, denied access, or failed/invalid API response | HTTP 200, `uncertain`, `WHEAT_VALIDATION_UNAVAILABLE` | Skipped |

No crop confidence is fabricated from an API label. Crop confidence remains null. Scans remain in history, and blocked results have no disease diagnosis or recommendation.

## Verification and acceptance

Automated tests mock external HTTP responses and exercise wheat, non-wheat, ambiguity, refusals, malformed output, thought-only output, timeouts, HTTP failures, missing keys, stream preservation, metadata stripping, and the upload-to-result gate. Tests disable real API credentials and never make paid calls.

Live API behavior and agricultural wheat recognition are separate acceptance checks. Evaluate expert-labeled wheat and non-wheat phone photos, including similar cereals/grasses, diseased leaves, roots/heads, blur, indoor scenes, and unrelated objects before claiming reliable wheat validation. Report false-wheat and false-not-wheat rates on an independent split. The disease model's experimental accuracy does not measure this gate or the combined pipeline.

References: [Gemini image inputs](https://aistudio.google.com/docs/image-understanding), [structured outputs](https://aistudio.google.com/docs/structured-output), [Interactions API](https://aistudio.google.com/docs/interactions-overview), [free-tier verification](https://aistudio.google.com/docs/verification), [pricing](https://aistudio.google.com/docs/pricing#gemini-3.5-flash-lite).

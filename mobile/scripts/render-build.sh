#!/usr/bin/env bash
set -euo pipefail
if [[ "${API_BASE_URL:-}" != https://*/api/ ]]; then
  echo "Set API_BASE_URL to the public HTTPS backend URL ending in /api/." >&2
  exit 1
fi
flutter_version=3.44.8
flutter_revision=058e0af2c2b57e369d905a03ac9748b0ebf543c6
sdk_dir="${XDG_CACHE_HOME:-$HOME/.cache}/roshan-khet/flutter-${flutter_version}"
if [[ ! -x "$sdk_dir/bin/flutter" ]]; then
  mkdir -p "$(dirname "$sdk_dir")"
  git clone --depth 1 --branch "$flutter_version" https://github.com/flutter/flutter.git "$sdk_dir"
fi
if [[ "$(git -C "$sdk_dir" rev-parse HEAD)" != "$flutter_revision" ]]; then
  echo "Cached Flutter SDK does not match the pinned release revision." >&2
  exit 1
fi
export PATH="$sdk_dir/bin:$PATH"
flutter config --no-analytics
flutter pub get
flutter build web --release --dart-define="API_BASE_URL=$API_BASE_URL"

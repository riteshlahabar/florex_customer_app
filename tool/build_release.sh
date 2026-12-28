#!/usr/bin/env sh
# Release build for the FLOREX customer app. Always obfuscates and keeps the
# symbols (needed to read crash stack traces) in build/symbols.
#
#   tool/build_release.sh https://api.example.com/api/v1 1.0.0 [apk|appbundle|ipa] [build number]
#
# The build number must go up with every upload to a store; without it the one in
# pubspec.yaml is used.
set -eu

API_BASE_URL="${1:?usage: tool/build_release.sh <https api base url> <app version> [apk|appbundle|ipa]}"
APP_VERSION="${2:?usage: tool/build_release.sh <https api base url> <app version> [apk|appbundle|ipa]}"
TARGET="${3:-apk}"
BUILD_NUMBER="${4:-}"

case "$API_BASE_URL" in
  https://*) ;;
  *) echo "The API base URL must start with https:// for a release build." >&2; exit 1 ;;
esac

case "$TARGET" in
  apk|appbundle|ipa) ;;
  *) echo "Target must be apk, appbundle or ipa." >&2; exit 1 ;;
esac

case "$BUILD_NUMBER" in
  *[!0-9]*) echo "The build number must be a whole number." >&2; exit 1 ;;
esac

if [ "$TARGET" != "ipa" ] && [ ! -f android/key.properties ]; then
  echo "android/key.properties is missing, so this build cannot be signed. See ARCHITECTURE.md -> Release signing." >&2
  exit 1
fi

flutter build "$TARGET" --release \
  --obfuscate \
  --split-debug-info=build/symbols \
  --build-name="$APP_VERSION" ${BUILD_NUMBER:+--build-number="$BUILD_NUMBER"} \
  --dart-define=FLOREX_API_BASE_URL="$API_BASE_URL" \
  --dart-define=FLOREX_APP_VERSION="$APP_VERSION"

#!/usr/bin/env bash
# Rebuild a release from its tag and check that the published APK is the same.
#
# Usage: just verify-release v0.6.0 [path/to/downloaded.apk]
#
# Without a path it downloads the APK from the GitHub release. See
# docs/verifying-releases.md.
set -euo pipefail
# Also stop on errors inside of "$(...)".
shopt -s inherit_errexit

REPO="m1sterc001guy/fedimintd-mobile"
# The Dart compiler records the path of the checkout, so the build has to run at
# the same path as in CI (.github/actions/android-build).
BUILD_DIR="/tmp/fedimintd-mobile"

TAG="${1:-}"
FILE="${2:-}"
if [ -z "$TAG" ]; then
  echo "usage: just verify-release <tag> [path/to/downloaded.apk]" >&2
  exit 2
fi
if [ "$(uname -sm)" != "Linux x86_64" ]; then
  echo "error: releases are built on x86_64 Linux and can only be verified there" >&2
  exit 2
fi
if [ -e "$BUILD_DIR" ]; then
  echo "error: $BUILD_DIR already exists. Remove it and try again." >&2
  exit 2
fi
if [ -n "$FILE" ] && [[ "$FILE" != *.apk ]]; then
  echo "error: $FILE is not an .apk" >&2
  exit 2
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Prints the path of the published APK.
download() {
  local url
  url="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/tags/$TAG" |
    jq -r 'first(.assets[] | select(.name | endswith(".apk")) | .browser_download_url) // empty')"
  if [ -z "$url" ]; then
    echo "error: the GitHub release $TAG has no .apk file" >&2
    return 1
  fi
  echo "Downloading $url" >&2
  curl -fL --progress-bar -o "$WORK/${url##*/}" "$url"
  echo "$WORK/${url##*/}"
}

# Builds the APK in a new checkout of the tag.
build() {
  git clone --quiet --depth 1 --branch "$TAG" "https://github.com/$REPO" "$BUILD_DIR"
  COMMIT="$(git -C "$BUILD_DIR" rev-parse HEAD)"
  if ! grep -qs "remap-path-prefix" "$BUILD_DIR/scripts/build-android.sh"; then
    echo "error: $TAG is older than reproducible builds and cannot be verified" >&2
    rm -rf "$BUILD_DIR"
    return 1
  fi
  echo "Building the APK of $TAG ($COMMIT). This takes a while."
  (
    cd "$BUILD_DIR"
    nix develop .#android --command ./scripts/build-android.sh release
  )
}

# Unpacks $1 into the directory $2, to list what differs.
unpack() {
  mkdir "$2"
  # A damaged file makes this fail, but it still unpacks what it can.
  unzip -q "$1" -d "$2" || true
}

if [ -n "$FILE" ]; then
  published="$FILE"
else
  published="$(download)"
fi
build

# Our build is unsigned. Copy the published signature onto it: it only fits if
# every other byte is the same, and then the two files are identical.
unsigned=("$BUILD_DIR"/build/app/outputs/flutter-apk/fedimintd_mobile-*-release-*.apk)
ours="$WORK/ours.apk"
apksigcopier copy "$published" "${unsigned[0]}" "$ours" || cp "${unsigned[0]}" "$ours"

echo
echo "Published APK: $(sha256sum "$published" | cut -d' ' -f1)"
echo "Our build:     $(sha256sum "$ours" | cut -d' ' -f1) (with the published signature)"
if cmp -s "$published" "$ours"; then
  echo "MATCH: the published APK was built from commit $COMMIT"
  rm -rf "$BUILD_DIR"
  exit 0
fi
echo "NO MATCH. Files that differ:"
unpack "$published" "$WORK/published"
unpack "$ours" "$WORK/ours"
(cd "$WORK" && diff -rq --no-dereference published ours) || true
echo "Our build is in $BUILD_DIR"
exit 1

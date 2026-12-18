# Recipes reference $ROOT. The default Nix shell exports it, but the other
# shells (android, verify) do not. Defining it here works in all of them.
export ROOT := justfile_directory()

generate:
  flutter_rust_bridge_codegen generate --rust-input=crate --rust-root=$ROOT/rust/fedimintd_mobile --dart-output=$ROOT/lib/
  # `freezed_annotation` requires this build step, which gives us rust-like pattern matching in dart's codegen
  flutter pub run build_runner build --delete-conflicting-outputs

build-linux:
  $ROOT/scripts/build-linux.sh

build-debug-apk:
  nix develop "$ROOT#android" --command $ROOT/scripts/build-android.sh debug

build-release-apk:
  nix develop "$ROOT#android" --command $ROOT/scripts/build-android.sh release

run: build-linux
  flutter run

test:
  flutter test

# Rebuild a release and check that the published APK is identical
verify-release tag file="":
  nix develop "$ROOT#verify" --command $ROOT/scripts/verify-release.sh {{tag}} {{file}}

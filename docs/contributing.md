# Contributing

## Development

Fedimint Mobile uses nix and nix flakes to manage dependencies and build the project.

### Installing Nix

First, install nix:

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

### Enter Developer Environment

Then enter the nix developer environment. First invocation will take some time.

```bash
nix develop
```

`nixpkgs` in `flake.nix` decides the Flutter version, and `rust-toolchain.toml` the Rust
version, for development and CI alike.

### Building

Build a debug APK and install it on a phone that has USB debugging enabled:

```bash
just build-debug-apk
nix develop .#android --command adb install -r "$(ls -t build/app/outputs/flutter-apk/*.apk | head -1)"
```

`just build-release-apk` builds an unsigned release APK. Both build in the `android` shell of
`flake.nix`, which has the Android SDK, NDK, JDK, Flutter and Rust. CI uses the same shell
and `scripts/build-android.sh`. If Gradle fails to install an SDK package, add it to
`androidSdk` in `flake.nix`.

Debug builds are signed with the key in `~/.local/share/fedimintd-mobile-android`. Keep it:
a phone refuses updates signed with a different key, and uninstalling the app deletes its
data.

If you used the former Docker build, make your first build in that same checkout, so that it
picks up your existing key from `.docker-cache/android`. On a new machine or in a fresh
clone, copy that `debug.keystore` to the folder above first.

## Releases

The release APKs are reproducible. See [verifying releases](verifying-releases.md). After
publishing a release, run `just verify-release vX.Y.Z` to check it.

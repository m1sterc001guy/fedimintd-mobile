# Verifying Releases

The Android APK is reproducible. Building the same tag again gives the same file, byte for
byte, so anybody can check that the published one was built from the code in this
repository. It does not show that the code itself is safe.

## How to verify

You need x86_64 Linux, [Nix](contributing.md) and about 20 GB of free disk space. The build
takes about 15 minutes on a fast desktop, and longer on a laptop.

```bash
git clone https://github.com/m1sterc001guy/fedimintd-mobile && cd fedimintd-mobile
nix develop .#verify --command just verify-release v0.6.0
```

This downloads the APK from the GitHub release, rebuilds it, and prints `MATCH` or the files
that differ. Releases before reproducible builds, v0.5.0 and older, cannot be verified.

To check an APK that you already have, add its path:

```bash
nix develop .#verify --command just verify-release v0.6.0 ~/Downloads/fedimintd-mobile-0.6.0+60090-0123abcd.apk
```

To check the app that is installed on your phone, copy its APK to your computer first:

```bash
adb shell pm path org.fedimint.mobile       # prints package:/data/app/.../base.apk
adb pull /data/app/.../base.apk installed.apk
nix develop .#verify --command just verify-release v0.6.0 "$PWD/installed.apk"
```

## Which downloads can be verified

| Source | |
|---|---|
| APK on GitHub | Yes |
| APK on Zapstore | Yes, it is the one from the GitHub release |

## How it works

An APK contains its signature, and only we can create that. The script builds an unsigned
APK and copies the published signature onto it. The signature covers all other bytes, so it
only fits if both APKs are the same, and then the two files have the same hash.

Four things make the builds reproducible:

- `flake.lock` pins every tool, including the Android SDK and the compilers.
- `scripts/build-android.sh` removes the paths of the build machine from the native code.
- `scripts/build-android.sh` names the commit that the native code reports as its version.
  Otherwise it would depend on whether `git status` shows changes.
- Releases are built in `/tmp/fedimintd-mobile`, in CI and by the script, because the Dart
  compiler records the path of the checkout.

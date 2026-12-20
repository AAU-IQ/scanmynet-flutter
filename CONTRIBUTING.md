# Contributing to scanmynet_sdk

## Repository layout

```
scanmynet_sdk/
├── android/build.gradle.kts    ← names the engine version (Maven Central)
├── android/src/main/kotlin/com/creative/tools/   ← Android host code for the engine
├── ios/ScanMyNet.xcframework/   ← prebuilt native iOS SDK (vendored binary)
├── ios/scanmynet_sdk.podspec    ← vendors the xcframework + its CocoaPods deps
├── lib/                        ← Dart/Flutter plugin code
├── pigeons/                    ← Pigeon platform channel definitions
└── example/                    ← runnable demo app
```

The plugin is self-contained. New developers only need this one repo.

The iOS integration uses CocoaPods only (no Swift Package Manager). The native
SDK ships as the bundled `ios/ScanMyNet.xcframework`.

## First-time setup

```bash
git clone git@bitbucket.org:creativeadvtech/scanmynet_sdk.git
cd scanmynet_sdk
fvm flutter pub get
```

## Building the example app

```bash
cd example
fvm flutter build apk --release "--dart-define=SMN_API_KEY=<api-key>"
```

## Updating the measurement engine (Android)

The Android side has no bundled binaries. The engine is one line in
`android/build.gradle.kts`:

```kotlin
implementation("io.github.aau-iq:scanmynet-core:X.Y.Z")
```

Gradle downloads it from Maven Central. A tag on `scanmynet-core` publishes a
new version there. After changing the version, rebuild the example
(`flutter build apk --debug`) and run a scan on a real phone: the engine's API
can change between versions, and the host code must follow it.

The Kotlin host code lives in `android/src/main/kotlin/com/creative/tools/`.
It came from the `tools` module of `scanmynet-android` and is now kept here.
`HOST_VERSION` in `network/scan/NetworkScan.kt` is what each report sends as the
SDK version.

## Updating the bundled iOS framework

Unlike the self-contained Android AARs, the iOS SDK is **not** standalone — it
links three third-party frameworks (`Alamofire`, `XMLCoder`, `BlueSocket`).
These are declared as `s.dependency` lines in `ios/scanmynet_sdk.podspec`
and resolved from the public CocoaPods trunk during `pod install`, so they are
**not** bundled. Only the proprietary `ScanMyNet.xcframework` is vendored.

The usual way needs no Mac: on Bitrise, run the `build_sdk` workflow of the
`scanmynet-ios` app on the branch to bundle. Its artifact,
`ScanMyNet.xcframework.zip`, holds the folder that replaces
`ios/ScanMyNet.xcframework` here. Delete the old folder first, so that no file
of the old build stays behind.

To rebuild `ios/ScanMyNet.xcframework` by hand from the `scanmynet-ios` repo:

```bash
# In the scanmynet-ios repo (which has its Pods installed via `pod install`):
xcodebuild archive -workspace ScanMyNet.xcworkspace -scheme Production \
  -configuration 'Production Release' -destination 'generic/platform=iOS' \
  -archivePath build/ScanMyNet-iphoneos \
  SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES

xcodebuild archive -workspace ScanMyNet.xcworkspace -scheme Production \
  -configuration 'Production Release' -destination 'generic/platform=iOS Simulator' \
  -archivePath build/ScanMyNet-iphonesimulator \
  SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES

xcodebuild -create-xcframework \
  -framework build/ScanMyNet-iphoneos.xcarchive/Products/Library/Frameworks/ScanMyNet.framework \
  -debug-symbols "$PWD/build/ScanMyNet-iphoneos.xcarchive/dSYMs/ScanMyNet.framework.dSYM" \
  -framework build/ScanMyNet-iphonesimulator.xcarchive/Products/Library/Frameworks/ScanMyNet.framework \
  -debug-symbols "$PWD/build/ScanMyNet-iphonesimulator.xcarchive/dSYMs/ScanMyNet.framework.dSYM" \
  -output ../scanmynet_sdk/ios/ScanMyNet.xcframework
```

If the SDK's own dependency set changes, update the `s.dependency` lines in
`ios/scanmynet_sdk.podspec` to match `scanmynet-ios/Podfile.lock`.

That lock file is not committed to `scanmynet-ios`, and its `Podfile` leaves
`Alamofire` and `BlueSocket` unpinned, so the versions a framework was built
against exist only on the machine that built it. Whoever rebuilds the framework
must send their `Podfile.lock` with it, and the pins here must be checked
against it before release.

### Library evolution (important)

The framework is archived with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, so it links
against the **resilient** ABI of its Swift dependencies. The host app must
therefore rebuild those same pods with library evolution, or the app crashes at
launch with a dyld `Symbol not found` error (e.g. a missing Alamofire witness
symbol). This is enforced by the `post_install` hook in `example/ios/Podfile`,
which sets `BUILD_LIBRARY_FOR_DISTRIBUTION=YES` on `Alamofire`, `XMLCoder`, and
`BlueSocket`. Any app consuming this plugin needs the same hook — see
the [iOS setup section in the README](README.md#ios-setup).

Dependency versions are pinned **exactly** in the podspec because a precompiled
Swift binary is bound to the exact symbol tables it was built against — even a
patch bump (e.g. Alamofire 5.11.1 → 5.11.2) can drop a symbol and crash at
launch.

## Running Pigeon (platform channel code generation)

If you change `pigeons/messages.dart`, regenerate the platform channel glue:

```bash
fvm dart run pigeon --input pigeons/messages.dart
```

This updates:
- `lib/src/messages.g.dart`
- `android/src/main/kotlin/.../Messages.g.kt`
- `ios/scanmynet_sdk/Sources/scanmynet_sdk/Messages.g.swift`

## Releasing to pub.dev

A published version is frozen and its number can never be reused, so check
before you push the button:

1. Bump `version` in `pubspec.yaml`.
2. Bump the install snippet in `README.md` — it is a hand-written literal and
   does not follow `version`.
3. Add a `CHANGELOG.md` entry. Don't edit entries already on pub.dev; those are
   frozen, and editing here just makes the two disagree.
4. `flutter pub publish --dry-run` — expect `0 warnings`. Commit first, or it
   warns about the dirty tree.
5. Merge to `main`, then:

   ```bash
   git checkout main && git pull
   flutter pub publish
   git tag -a v<version> -m "scanmynet_sdk <version>" && git push origin v<version>
   git mirror
   ```

## Mirroring to GitHub

`repository:` points at https://github.com/AAU-IQ/scanmynet-flutter because this
repo is private. Push the mirror after every merge:

```bash
git mirror
```

It works from any branch and never touches your working tree. Verify with
`git rev-list --count github/main..origin/main` — `0` means GitHub is current.

One-time setup in a fresh clone:

```bash
git remote add github https://github.com/AAU-IQ/scanmynet-flutter.git
git config alias.mirror '!git fetch --quiet origin main && git push --follow-tags github origin/main:refs/heads/main'
```

Automating this server-side needs repo admin (Bitbucket Pipelines keys, GitHub
deploy keys) which we don't have. If that changes, restore the pipeline from
commit 41d5750.

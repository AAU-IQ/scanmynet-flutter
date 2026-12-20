# Contributing to scanmynet_sdk

## Repository layout

```
scanmynet_sdk/
├── android/build.gradle.kts    ← names the engine version (Maven Central)
├── android/src/main/kotlin/com/creative/tools/   ← Android host code for the engine
├── ios/scanmynet_sdk.podspec    ← names the engine version and downloads it (GitHub release)
├── ios/scanmynet_sdk/Sources/   ← iOS host code for the engine, and its generated Swift interface
├── tool/vendor_core_swift.py   ← prepares that generated Swift interface
├── lib/                        ← Dart/Flutter plugin code
├── pigeons/                    ← Pigeon platform channel definitions
└── example/                    ← runnable demo app
```

The plugin is self-contained. New developers only need this one repo.

The iOS integration uses CocoaPods only (no Swift Package Manager).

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

## Updating the measurement engine (iOS)

The iOS side has no bundled binaries either. `ios/scanmynet_sdk.podspec` names
the engine at its top:

```ruby
core_version = 'X.Y.Z'
core_sha256 = '…'
```

On `pod install` it downloads
`ScanMyNetCore-X.Y.Z.xcframework.zip` from the GitHub releases of
`AAU-IQ/scanmynet-artifacts`, refuses a file with another SHA-256, and unpacks
it to `ios/ScanMyNetCore.xcframework` (git-ignored). A tag on `scanmynet-core`
publishes a new release there.

To move to another version, change three things together:

1. `core_version` in the podspec.
2. `core_sha256`: the SHA-256 of that release's zip (`shasum -a 256 <zip>`).
3. `Core/ScanMyNetCore.swift`, the engine's generated Swift interface. The
   release zip does not contain it. Generate it in `scanmynet-core` at the same
   tag (`bindings/ios/build-xcframework.sh`), then run:

   ```bash
   python tool/vendor_core_swift.py /path/to/ScanMyNetCore.swift
   ```

   The tool gives five engine types a `Core` prefix (`CoreScanConfig`,
   `CoreScanError`, `CoreScanProgress`, `CoreScanResult`, `CoreScanStep`),
   because the Pigeon messages in the same module have those names. A generated
   file from another engine version than the binary fails at start-up, on the
   interface's own checksum test.

Then build the example on a Mac or on CI and run a scan on a real iPhone.

The Swift host code lives in `ios/scanmynet_sdk/Sources/scanmynet_sdk/Host/`.
It came from `scanmynet-ios` and is now kept here. `hostVersion` in
`Host/ScanMyNetManager.swift` is what each report sends as the SDK version.
`Sources/scanmynet_sdk_objc/` holds the one Objective-C helper, which reads the
default gateway from the routing table.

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

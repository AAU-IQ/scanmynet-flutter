## Unreleased

Both platforms. The version number is set when this is released.

* **Changed (both):** the scan now runs in one shared measurement engine on Android
  and on iOS, so both make the same report from the same code.

* **Changed (Android):** the plugin no longer bundles any Android binary. The engine,
  `io.github.aau-iq:scanmynet-core:0.3.1-beta.2`, comes from Maven Central, and the small Kotlin
  host code it needs is part of the plugin. The plugin's own Maven folder and the JitPack
  repository are gone. Your Gradle files need no change. The engine has native code for
  `arm64-v8a`, `armeabi-v7a` and `x86_64`, so your app grows by a few MB.
* **Fixed (Android):** the router's make and model are taken only from the router itself. Before,
  another device on the network (a TV, a PC) could be reported as the router. When the router
  does not answer, those fields are empty.
* **Fixed (Android):** the Wi-Fi congestion step no longer fails when Android has no
  saved list of nearby networks. The SDK asks Android for one scan and waits up to 8 seconds.
* **Changed (iOS):** the plugin no longer bundles `ScanMyNet.xcframework`. On the first
  `pod install`, the podspec downloads the engine `0.3.1-beta.2` from its public GitHub release
  (`ScanMyNetCore.xcframework`, about 38 MB as a zip, and its Swift interface) and checks the
  SHA-256 of both, so that machine needs internet access to `github.com`. The small Swift host
  code the engine needs is part of the plugin.
* **Removed (iOS):** the `Alamofire`, `XMLCoder` and `BlueSocket` pods. If your `Podfile` sets
  `BUILD_LIBRARY_FOR_DISTRIBUTION` for them in `post_install`, remove that block.
* **Fixed (iOS):** on the dev environment the report link pointed at an address that
  no longer exists.
* **Added:** `ScanProgress.skippedReason`. When the router keeps UPnP off, the router step is no
  longer an error: its progress event carries the reason in English, and the router's make and
  model stay empty. No `ScanError` comes for it.
* **Added:** `ScanStep.ontReading`. No scan started from Dart reports it yet, as the plugin has no
  option for the login that step needs. If you `switch` over every `ScanStep`, add a case for it.
* **Pigeon schema 7** (was 5), for the new step and the skipped reason.

## 1.5.0

Both platforms. **Both native binaries are rebuilt in this release** (the bundled Android
`tools:1.11` and the iOS `ScanMyNet.xcframework`). No API change.

* **Changed (both, bundled SDKs):** the source of the speed test changed. The plan is the same
  one on Android and iOS as before: the same payload sizes, the same limits, the same arithmetic
  and decimal Mbps. Don't trend a customer's speed across this upgrade.
* **Check on Android:** the speed test now sends plain HTTP, so your app has to permit cleartext
  traffic (step 2 of "Platform setup", "Android" in the README). Router identification already needed
  it, so an app that followed the README has nothing to do. Without it the scan still finishes,
  but the report has no speed result.
* **Nothing to do on iOS:** the speed test needs no `Info.plist` key. It does not go through
  `URLSession`, so App Transport Security does not apply to it.
* **Changed (Android, bundled SDK):** `tools:1.11` (was 1.10).
* **Changed (iOS, bundled SDK):** `ios/ScanMyNet.xcframework` is rebuilt from `scanmynet-ios`
  with Xcode 26.6 (Swift 6.3.3). 1.4.1 was built with Xcode 27 and needed Xcode 27 to build an
  app; this build needs Xcode 26.6 or later.

## 1.4.1

iOS only.

* **Fixed (iOS, bundled SDK):** the router is now pinged in the connection-quality test, so
  `ReportData.connectionQuality` has the entry with `isSubscriberRouter == true` on iOS as on
  Android, and its `averagePingTime`, `packetsDropped`, `numPacketsSent`, `pingQuality` and
  `packetLossQuality` are filled in. The SDK only pinged a host that answered an HTTPS request, and a
  home router rarely does, so on iOS the router was left out and an app reading the router's ping and
  packet loss from that entry got nothing. A router that does not answer the ping now reads as 100%
  packet loss.
* **Changed (iOS):** `ios/ScanMyNet.xcframework` is rebuilt from `scanmynet-ios` with Xcode 27
  (Swift 6.4). **Building an app with this plugin now needs Xcode 27 or later**; Xcode 26 cannot
  import the framework. No API change.
* **Fixed (example app):** the example's `Podfile` raises every pod to iOS 15.0, the lowest Xcode 27
  accepts; pods that still declared 9.0–13.0 failed the build with "Target Integrity". An app of
  your own may need the same `post_install` lines.

## 1.4.0

Both platforms. **Pigeon schema 5: both native binaries are rebuilt in this release**
(the bundled Android `tools:1.10` and the iOS `ScanMyNet.xcframework`); `configure()`
throws on a mismatch.

* **Added (both):** the status the customer sees for the ping and packet loss, for an app that
  draws its own screen: `DnsQuality.pingQuality`, `packetLossQuality`, `pingQualityColor` and
  `packetLossQualityColor` (`excellent` / `good` / `moderate` / `poor`, or null; the colour is
  `green`, `yellow` or `red`). The ping is rated by the limits the provider sets in its dashboard,
  so show the rating as given. `connectionQualityColor` is unchanged.
* **Added (both):** `ReportData.recommendedActions` (the customer's advice, most urgent first,
  each text by language) and `ReportData.noInstructions` ("No instructions" by language when the
  overall status is Good and there is nothing to do). Both are null from an older backend.
* **Changed (Android, bundled SDK):** `tools:1.10` (was 1.9).
* **Changed (iOS, bundled SDK):** `ios/ScanMyNet.xcframework` is rebuilt from `scanmynet-ios`. It
  decodes the new report fields, so the iOS plugin fills `pingQuality`, `packetLossQuality`,
  `pingQualityColor`, `packetLossQualityColor`, `recommendedActions` and `noInstructions` like
  Android does.
* **Fixed (Android, bundled SDK):** the Wi-Fi frequency is sent in GHz from one conversion, and as
  `null` when Android does not know it. It used to send `-0.001` for the connected network when
  Android reported `-1`, which the portal read as a band. The backend now also reads a frequency in
  GHz or MHz the same way, and treats a missing one as unknown (the dashboard no longer says
  "Connected to a 2.4GHz network" for every scan without a frequency).
* **Documented:** the units of the Wi-Fi fields (`frequency` GHz, `signalStrength` dBm, `channelWidth`
  MHz; `null` when not known) in the README. No API change.
* **Needs the matching backend** to be filled in; an older backend leaves the new fields null.

## 1.3.1

Both platforms. No API change, and the same Pigeon schema 4 as 1.3.0.

* **Fixed (both):** the report link in `ScanResult.reportUrl` no longer carries a `#`. It
  is `<viewer root>view-report?verification_token=<token>`, where it used to be
  `<viewer root>#/view-report/?verification_token=<token>`. The portal now routes by path,
  and a link with a `#` opens its home page and then its login screen instead of the
  report. Android: this plugin builds the link. iOS: `ScanMyNet.xcframework` is rebuilt from
  `scanmynet-ios` v1.2.1. Reports opened from this version need the portal release that
  routes by path; a link from 1.3.0 or earlier needs the earlier one.

## 1.3.0

Both platforms. **Pigeon schema 4: rebuild both native binaries together** (the
bundled Android `tools:1.9` and the iOS xcframework); `configure()` throws on a
mismatch.

* **Added (both):** a scan started on the wrong network (on 4G, or on another
  provider's Wi-Fi) is now refused before it starts, instead of hanging or
  returning empty data. It arrives as `ScanFailed` with the new
  `ScanErrorKind.notAlWatani`, whose `message` is the English customer text; see
  the README ("Scans on the wrong network"). Fails open: a backend that is down,
  slow or unconfigured never blocks a scan.
* **Added (both):** `ScanConfig.packageSpeedMbps`, optional. When the app knows
  the customer's subscribed speed, the report rates the download speed by the
  share of it delivered (Good from 80%, Moderate from 50%) instead of the fixed
  bands. Unset, nothing changes. Values that cannot be a speed are dropped by the
  native SDK rather than sent. It rides the same schema 4 as the network guard,
  as a field of `ScanConfig`.
* **Added (both):** `ScanConfig.packageKey`, optional. The provider's code for the
  customer's subscription package: the backend looks the package up and rates the
  download speed with that package's own limits, and the report names it. Unset, or
  a key the backend does not know, nothing changes (the package speed, then the fixed
  bands, apply). The key is trimmed and a blank key is not sent. The last field of
  `ScanConfig`, on the same schema 4.
* **Changed (Android, bundled SDK):** `tools:1.9` (was 1.7), which carries the
  check and the package key above. It calls the backend's new
  `GET /api/v1/network/check`.
* **Changed (iOS, bundled SDK):** `ScanMyNet.xcframework` rebuilt from
  `scanmynet-ios` v1.2.0, with the same checks, package speed and package key.
* **Fixed (both):** `sdkDetails.start`, the scan's start time, went out on a
  12-hour clock with no AM/PM marker, so any scan from 13:00 to 23:59 UTC arrived
  12 hours early and midnight arrived as `12:xx`. It is now UTC on a 24-hour
  clock (`yyyy-MM-dd HH:mm:ss`). Reports already stored keep the old, ambiguous
  value, and nothing in a report says which format it carries. The portal
  derives their start from the report's creation time minus `duration`, when
  that duration is plausible for one scan (up to 30 minutes).
* **Fixed (iOS):** every scan after the first in the same app session reported
  the *first* scan's `start`, an ever-growing `duration` and duplicated
  traceroute entries, because the report was built once per process. Each scan
  now starts a fresh report, keeping only the key, the app name and the location.
* **Changed (backend, no SDK upgrade needed):** the download-speed rating in
  `customerInternetSpeed.connectionQuality` is now Good above 30 Mbps, Moderate
  15 to 30 and Poor below 15. It was Good from 7.5 and Poor below 5. Applies to
  reports submitted after the backend is deployed; stored reports keep their old
  label.
* **Changed:** `sdkDetails.routeThisSDK` now says `v1.9.0` from Android and
  `v1.2.0` from iOS. Every earlier build said `v1.6.0` (Android) or `v1.0.0`
  (iOS), whatever it contained, so those two values mean "before the 24-hour
  `start` fix".
* **Changed (backend, no SDK upgrade needed):** a connected device's
  `connectionQualityColor` is now the worse of its packet loss and its average
  ping. It used to look at packet loss only, so a device that answered every ping
  slowly was "Good" beside a graph showing a high ping. Applies to reports
  submitted after the backend is deployed; stored reports keep their old rating.
* **Changed (backend, no SDK upgrade needed):** each router and DNS entry of
  `connectionQuality` is also rated on its own for the web report (excellent,
  good, moderate or poor, for ping and for packet loss). `DnsQuality` does not
  carry those ratings; `connectionQualityColor` is unchanged. A device's
  rating now ignores a ping of 0 from a lost packet.
* **Changed:** `ScanErrorKind` gained `notAlWatani` as its last value. A
  `switch` over `ScanErrorKind` with no default branch needs a new case.
* **Docs:** `DnsQuality.layerRanking` was documented as 1 local, 2 unknown, 3
  external. It is the layer the portal's DNS config gives the server (0 router, 1
  or 2 as the admin set it, 2 when the server has no config); nothing in the
  backend treats it as local or external. No code change.

## 1.2.1

Documentation only; no code change from 1.2.0.

* **Docs:** reworded the 1.2.0 entry below.

## 1.2.0

Both platforms. A new speed test, and **iOS 15 is now the minimum** — raise your
app's iOS deployment target before upgrading.

* **Changed (both, bundled SDKs):** a new speed test, with the same plan on
  Android and iOS so a customer gets the same number on either phone. Payloads
  grow from 100 KB and stop growing once a request takes a second; each
  direction is capped at 150 MB and 45 s; the figure is the 90th percentile of
  the per-request rates, timed from when each request's headers go out, minus
  the server's own processing time.
  The old test downloaded a fixed 50 MB file with no time limit, so on a slow
  line one scan could run for over a quarter of an hour, and a host that could
  not be reached cost two minutes before it failed.

* **Changed (both):** speeds are in decimal Mbps. The old figure was Mibit/s,
  which reads 4.86% low, so readings from this release are not comparable with
  earlier ones for the same connection.

* **Breaking (iOS):** the bundled framework now targets iOS 15.0 (was 12.0), as
  Xcode 27 rejects anything lower, and the podspec follows. An app still on 13.0
  or 14.0 fails `pod install` with "required a higher minimum deployment target".

* **Internal (Android):** `tools:1.7`. It drops `fr.bmartel:jspeedtest`, last
  released in 2018; the new test uses OkHttp, which was already a dependency.

The public API, the report fields and the platform channel are unchanged. The
new test measures latency and jitter too, but the report has no field for them
yet, so neither reaches Flutter.

## 1.1.11

All iOS. One plugin fix, plus a rebuilt native SDK carrying two more — every
iOS report so far has been filed under the wrong customer key, and the upload
figure in all of them was wrong.

* **Fix (iOS):** the customer key never reached the native SDK, so reports were
  filed against another customer and could not be found in the dashboard.
  `ScanConfig.userKey` and `ScanConfig.requestKey` are the same field on the
  wire — both become the report's `key` — but each bridge read only one of them:
  Android took `userKey`, iOS took `requestKey`. An app setting just `userKey`,
  the documented customer key, left iOS with nothing, and the native
  `ScanMyNetConfiguration` then substituted its own built-in fallback key. The
  submission still returned 200 with a report id, so nothing looked wrong. Both
  platforms now read `userKey` first and fall back to `requestKey`, so either
  name works on both and apps setting only one keep working.

* **Fix (iOS, bundled SDK):** reports named the wrong app. `Report.init()` set
  `app = "ScanMyNet"` and nothing ever set it again, because the native
  configuration had no way for a caller to say what its app was called — so
  every iOS report claimed to come from an app called ScanMyNet whoever had
  actually embedded the SDK, while Android sent the embedding app's name.
  `ScanConfig.appName` now reaches iOS and is applied when non-blank; unset, the
  old value stands.

* **Fix (iOS, bundled SDK):** the scan stopped at 25% on every scan after the
  first in a session. The connectivity step counts completed server checks
  against the server count to know when it is done, and that counter was reset
  only on `cancel()` — never on a scan that completed. The second scan began
  counting from the first one's leftovers, the count started past the total, the
  comparison never came true and nothing handed the step on. Two narrower stalls
  in the same step are closed with it: an empty server list, and a completion
  arriving late from a cancelled scan.

* **Fix (iOS, bundled SDK):** the upload reading was pinned to 1–3 Mbit/s
  whatever connection it ran over, while the download on the same scan was
  accurate. URLSession offers `h2` in ALPN and the speed-test host accepts it,
  and an HTTP/2 stream is bounded by the peer's flow-control window — that host
  never raises it from the 65535-byte default, so a 10 MB upload spent 98% of
  its time blocked waiting for `WINDOW_UPDATE`. The upload ran at window/RTT
  rather than at the line rate, which is why the number never moved and why it
  fell further the further a user was from the server. The upload leg now writes
  HTTP/1.1 over its own connection with ALPN pinned, the way the Android SDK
  always has. Downloads are unaffected and unchanged.

## 1.1.9

All Android, and **required if your app uses Jetpack Compose** — on every
earlier release the SDK could crash a Compose host app that never called
ScanMyNet at all.

* **Fix (Android):** the SDK shipped `xmlpull:xmlpull:1.1.3.1`, a 2003 jar that
  redeclares `org.xmlpull.v1.XmlPullParser` — a class Android already provides.
  Shipping it moved the type into R8's *program* set, so R8 renamed it and
  rewrote Compose's call sites to the renamed type. At runtime the framework
  returns a parser implementing the real interface, the call has no valid
  target, and **any `painterResource()` anywhere in the host app** — any Compose
  vector icon — died with an NPE inside `loadVectorResource`. No ScanMyNet call
  was needed to trigger it; adding the dependency was enough. Debug builds hit
  the same defect differently, as `XmlPullParserException:
  defineEntityReplacementText() not supported`.

* **Fix (Android):** the SDK also exposed `retrofit2:converter-jaxb` at `api`
  scope, which references `javax.xml.stream.*` — absent on Android. Consumers
  enabling R8 got a hard build failure until they added `-dontwarn` rules for a
  library they never asked for. Those rules are no longer needed.

* **Fix (Android):** five further dependencies with no code references are gone
  — Volley, WorkManager, AppCompat, Material and the Firebase Crashlytics
  *build* tool, which was being shipped as a runtime dependency. Smaller dex,
  and five fewer jars whose contents nobody had inspected.

Nothing in the SDK's behaviour or API changes. If you applied the
`exclude group: 'xmlpull'` workaround in your app's `build.gradle`, you can
remove it after upgrading.

## 1.1.8

All iOS, and **strongly recommended for anyone on 1.1.7** — on that release an
iOS scan could finish and then be thrown away.

* **Fix (iOS):** a completed scan was rejected by the backend with
  `local_devices - manufacturer: ensure this value has at least 1 characters`,
  and the whole report was discarded. Submission is all-or-nothing, so one blank
  field on one device cost every measurement in the scan — speed, ping,
  traceroute and all. Introduced in 1.1.7, where the manufacturer stopped being
  a fixed string and started being read for real.

* **Fix (iOS):** device manufacturers now resolve, for the first time. The SDK
  looks each one up from the MAC's OUI prefix in a 22,857-entry table that ships
  inside `ScanMyNet.framework` — but it was searching the *host app's* bundle
  for that table, where it has never been. The lookup therefore missed in every
  app that has ever embedded the SDK, and every device came back unnamed. That
  empty value is what 1.1.7 then submitted.

* **Fix (iOS):** `make` and `model_number` are now sent. The Android SDK reports
  the router's manufacturer as both `make` and `manufacturer`; iOS filled only
  the second. `model_number` was parsed out of the UPnP description and then
  dropped.

* **Fix (iOS):** an unresolvable DNS host submitted a blank `dns_ip` instead of
  falling back to its hostname, and an unreadable Wi-Fi address submitted a
  blank `ssid_ip` — the same blank-versus-absent confusion as above, at three
  more report boundaries.

## 1.1.7

All iOS. Nothing on the Dart side changed; every fix here is in the bundled
native SDK.

* **Fix (iOS):** the router was whichever device answered an SSDP search first.
  On a network with a TV or a set-top box, three consecutive scans could name
  three different "routers", and a gateway that answers no SSDP — most of them —
  was never among them. Since the connection-quality and server-connectivity
  steps both measure against that address, the whole link-quality measurement
  could be aimed at someone's television. The router is now the default route,
  which is what the Android SDK has always used.

* **Fix (iOS):** `routerMacAddress` is now reported. The backend only returns
  the router section of a report once it knows the router's MAC, and resolves
  the connected Wi-Fi network from it — so on iOS the router details and the
  Wi-Fi details were empty no matter what the scan found.

* **Fix (iOS):** a UPnP description missing any one field was discarded whole,
  so a router that omits, say, `modelDescription` produced no make, model or
  friendly name at all rather than the fields it did send. A gateway that
  answers no SSDP now falls back to the best other device that did, matching
  how the Android SDK picks.

* **Fix (iOS):** traceroute submitted nothing on every scan. Six traceroutes
  shared one serial queue against a 20-second budget, so the first consumed it
  and the rest never started. They now run concurrently, and whatever has been
  measured is reported when the budget expires rather than discarded.

* **Fix (iOS):** the speed test reported an upload of 0. It was posting to a URL
  that discards the request body after the first TCP window, so almost none of
  the payload left the device. See the README on comparing upload figures with
  Android — they will not match until Android moves to the same endpoint.

* **Fix (iOS):** ping, jitter and packet-loss readings. A reply was timed
  against whichever packet was sent most recently rather than the one it
  answered, so on a link where replies take longer than the send interval every
  latency was wrong. Lost packets are now recorded in the position they were
  lost, which is what the backend derives jitter from.

* **Fix (iOS):** every device in `localConnectedDevices` reported its
  manufacturer as "Unknown". The lookup had been resolving the real
  manufacturer from the MAC all along; the result was being dropped.

* **Fix (iOS):** the scan's `start` timestamp used the ISO week-numbering year
  and the device's local time zone, where Android sends the calendar year in
  UTC. Around New Year a scan was filed under the wrong year, and everywhere
  else it disagreed with Android by the device's UTC offset.

* **Added (iOS):** `networkUsageDown` / `networkUsageUp` — the traffic the scan
  itself moved. Previously Android-only.

* **Docs:** the README now lists what iOS cannot measure and why, so a thin
  Wi-Fi or congestion section can be told apart from a failed scan.

## 1.1.6

* **Fix (iOS):** packet loss and ping readings were partly invented. The
  "dropped" counter started at its maximum and counted down on each reply, and
  "sent" reported the number of packets intended rather than the number sent -
  so "everything was dropped" was the starting state, not a measurement. A host
  that answered 8 of 10 pings before the run ended early was reported as 73%
  packet loss instead of 20%. Ping targets that failed the reachability check
  were reported too, each carrying a full set of dropped packets without one
  having left the device. Both the per-host and per-device readings now report
  what actually happened.

* **Fix (iOS):** a second scan in the same session could sit on Connection
  Quality for 90 seconds and then submit the *previous* scan's ping results as
  its own. Per-scan state was only cleared on cancel, never on a scan that ran
  to completion.

* **Fix (iOS):** on networks that block ICMP outright, Connection Quality waited
  out its full 90-second timeout with nothing left to do. It now finishes as
  soon as every host is accounted for.

* **Changed (iOS):** the speed test now measures against the same server, with
  the same file sizes and the same sampling, as the Android SDK. It previously
  used NDT7, which measured against whichever M-Lab server it was handed - Tel
  Aviv, for scans run from Iraq - while Android measured against Scaleway in
  Paris. The same device on the same network got two numbers with no reason to
  agree. The `NDT7` pod dependency is gone; run `pod install` after upgrading.

* **Added (iOS):** `ScanResult.reportId` and `ScanResult.customerId` are now
  populated. They had been Android-only, so a Flutter app reading either got an
  answer on one platform and null on the other.

## 1.1.5

* **Fix (iOS):** a scan could stall on its first step indefinitely, showing
  `0% Working on Router UPNP` until the app was restarted. Router discovery
  sends an SSDP M-SEARCH to a multicast address, and every way that could fail
  was a dead end that never told the scan to move on - including the 10s
  watchdog, which was disarmed by the very errors it existed to catch.
  Discovery now always ends, within its timeout at worst.

* **Fix (iOS):** cancelling a scan left the UI on "Scanning...". The SDK emitted
  a progress event *after* the cancel; that order is fixed, and the example
  ignores progress arriving when no scan is running.

* **iOS setup:** apps now need `com.apple.developer.networking.multicast` and
  `com.apple.developer.networking.wifi-info` entitlements, plus
  `NSBonjourServices` and an `NSAllowsLocalNetworking` ATS exception - a
  router's UPnP description is served over plain HTTP, which ATS blocks by
  default. Without these, router and LAN discovery silently find nothing. The
  README lists every key and what each one breaks. Multicast is not self-serve -
  Apple grants it per App ID on request.

## 1.1.4

* **Fix (iOS):** a scan whose report the server accepted could still arrive as
  `ScanFailed` with `kind: submission`, carrying the successful response body as
  its message. Reports listing blocked ports hit this, so it showed up on any
  network with a firewall.

  The backend serializes ports as numeric strings (`"20"`). Android's Gson
  coerces them; iOS's `JSONDecoder` threw, and the native SDK routed that decode
  error to its failure path. Fixed in the bundled `ScanMyNet.xcframework` — the
  report payload now also decodes fail-safe, so future drift yields
  `ScanResult.report == null` instead of failing a scan that succeeded.

  Binary only: no Dart or Swift API change. Android was never affected.

## 1.1.3

* **Fix (Android, crash):** cancelling a scan while the download speed test was
  running could kill the host app. Reproduces by starting a scan and turning
  Wi-Fi off from the notification shade during the download speed test.

  A cancelled scan disposes the native SDK's Rx chain, but the speed test keeps
  running — and cancelling closes its sockets, which makes it fail. That late
  error reached the thread's uncaught exception handler and took the process
  down. Fixed in the native SDK (`tools:1.5`); no API or behaviour change here.

  `ScanmynetSdk.cancel()` is the call that triggered it, so any app cancelling a
  scan — including on backgrounding — is affected.

## 1.1.2

Metadata only — no code, API, or behaviour change.

* `repository`/`homepage` now point at https://github.com/AAU-IQ/scanmynet-flutter.
  They previously pointed at a private URL that returned 404, so the links from
  pub.dev went nowhere. `issue_tracker` added.

## 1.1.1

* **Fix (Android, ship-blocking):** Android Studio and Play Console flagged apps
  using this plugin — two bundled native libraries had `LOAD` segments aligned
  to 4 KB, which Android 15+ cannot map on a 16 KB-page device.

  Both came from the native SDK's `com.synaptic-tools:traceroute` dependency:
  `libtraceroute.so` and the `libc++_shared.so` beside it, in `arm64-v8a` and
  `x86_64`. (32-bit ABIs are exempt.) Upstream has shipped no rebuild since
  2021, and the ELF headers could not be patched in place, so the library was
  rebuilt from the same sources with NDK 28.2 and
  `-Wl,-z,max-page-size=16384`. It arrives here as `tools:1.4`, which depends
  on `traceroute:1.0.1`.

  Nothing else in the plugin was affected — the other libraries named in the
  warning belong to Flutter itself (already 64 KB-aligned) or to other packages
  in the app. No API or behaviour change: all 56 `Java_*` JNI entry points are
  byte-identical to the previous build in every ABI.

  Verified in a consuming app: the final APK has zero unaligned 64-bit
  libraries, and every `.so` is `STORED` on a 16 KB boundary inside the zip as
  `extractNativeLibs=false` requires.

* Dropped the four superseded `tools` AARs and the old `traceroute` AAR from the
  bundled Maven repository — the plugin resolves exactly one version of each, so
  the rest were dead weight downloaded by every consumer. The bundled Maven
  repository drops from 5.3 MB to 2.4 MB on disk, and stops shipping the
  obfuscated `tools-1.1.aar` named in the 1.1.0 duplicate-class fix.

## 1.1.0

* **Fix (Android, build-blocking):** an app combining this plugin with another
  obfuscated AAR failed to build with
  `Duplicate class a.a … in modules <other>.aar and tools-1.1.aar`.

  The bundled `tools-1.1.aar` was published obfuscated, which renamed 61 of its
  classes into single-letter root packages (`a.a`, `b.a`, `c.a` …) — names any
  other obfuscated AAR also claims. The native SDK now publishes unobfuscated
  (`tools:1.3`); shrinking is the consuming app's job, and the keep rules it
  needs still ship via `consumerProguardFiles`. No API or behaviour change.

  Reported against `babylai_flutter`, and verified there: the duplicate-class
  check fails on `tools:1.1` and passes on `tools:1.3` with both AARs on the
  same runtime classpath.

* **Feature:** `ScanEnvironment.custom` points a scan at a self-hosted ScanMyNet
  deployment instead of ours. Pass the server root as `ScanConfig.customBaseUrl`
  — not an endpoint, since each SDK still appends its own `/api/v1/…` paths, so
  the deployment must expose the same endpoint names ours does. A trailing slash
  is optional.

  ```dart
  await sdk.configure(ScanConfig(
    apiKey: 'your-key',
    environment: ScanEnvironment.custom,
    customBaseUrl: 'https://smn.example.com/',
  ));
  ```

* `ScanConfig.customFrontendUrl` sets the report-viewer root when a different
  host serves it. Omitted, the viewer is served from `customBaseUrl` — never
  from our production host, which would put an operator's `verification_token`
  on our domain.

* `configure` throws `ArgumentError` when `custom` is selected without a base
  URL, and is now `async`, so that validation arrives as a rejected Future
  rather than a synchronous throw that would slip past `.catchError`.

* Android backend URLs now come from the native SDK's `Environment`
  (`tools:1.3`) instead of a table duplicated in this plugin, so a URL changes
  in one place. No Dart API change.

* Pigeon `schemaVersion` 2 → 3 (`ScanConfig` gained two fields). The native
  binaries must be rebuilt in step; a skewed pair throws on `configure`.

* Requires the rebuilt `ScanMyNet.xcframework` on iOS, which adds the native
  `Environment.custom(baseUrl:frontendUrl:)` case. Bundled.

## 1.0.2

* **Fix (Android, build-blocking):** consuming apps failed to resolve one of the
  native SDK's bundled dependencies. The bundled AAR repository was only
  registered on the plugin's own project, but the app resolves that dependency
  on its own runtime classpath. The repository (and JitPack, for a transitive
  dependency) is now registered with the whole consuming build, so no Gradle
  changes are needed in the host app.
* Docs: corrected the Android setup section — it previously claimed "no extra
  setup required". Consuming apps must declare location permissions (and grant
  `ACCESS_FINE_LOCATION` at runtime) and permit cleartext HTTP via a
  `networkSecurityConfig`, otherwise the Wi-Fi section is anonymised and the
  router's make/model comes back "Unknown".

## 1.0.1

* Docs: expanded the README with a full `Usage` / API section and a "Building
  your own UI from the report" guide mapping all 15 `ReportData` sections, plus
  a pointer to the example's `ReportSummaryCard`. No code changes.

## 1.0.0

* First stable release.
* `ScanResult` now carries the full report payload (`report`), plus `reportId`
  and `customerId`, alongside the existing hosted-report `reportUrl`.
* Added `ReportData` covering all 15 report sections.
* Added `AlertType` and `ActionType` open enums with an `unknown` fallback for
  values added by the backend after this release.
* Added a Pigeon schema version handshake between Dart and the native SDKs.

## 0.0.1

* Initial development release.

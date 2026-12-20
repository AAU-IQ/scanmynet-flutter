// Pigeon schema for the ScanMyNet Flutter plugin.
//
// This file defines the type-safe platform-channel contract between Dart and
// the native RouteThis ScanMyNet SDKs (Android `tools` module / iOS ScanMyNet).
//
//   Dart  -> Native : @HostApi  ScanHostApi   (configure / startScan / cancel)
//   Native -> Dart  : @FlutterApi ScanFlutterApi (started/progress/finished/
//                                                  dataPersisted/error/canceled)
//
// Regenerate after editing:
//   dart run pigeon --input pigeons/messages.dart
// (output paths are configured below via @ConfigurePigeon).
//
// IMPORTANT — the two native SDKs are NOT symmetric. This schema is the
// normalized union of both. Every cross-platform divergence is marked TODO.
// Verified source references:
//   Android: com.creative.tools.network.scan.NetworkScan (+ builder + *Callback)
//   iOS:     ScanMyNetManager / ScanMyNetDelegate (ScanMyNet.swift)

import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/src/main/kotlin/com/creativeadvtech/scanmynet_sdk/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.creativeadvtech.scanmynet_sdk'),
    swiftOut: 'ios/scanmynet_sdk/Sources/scanmynet_sdk/Messages.g.swift',
    swiftOptions: SwiftOptions(),
    dartPackageName: 'scanmynet_sdk',
  ),
)

// ---------------------------------------------------------------------------
// ENUMS
// ---------------------------------------------------------------------------

/// Selects the backend both platforms talk to. iOS maps it onto
/// `ScanMyNetConfiguration.Environment`; Android maps it to the matching
/// Retrofit base URL internally. Null defaults to [ScanEnvironment.production].
/// Native code maps explicitly by case — do NOT rely on index parity.
enum ScanEnvironment {
  staging,
  production,
  dev,

  /// A self-hosted deployment — an operator running their own ScanMyNet backend
  /// rather than ours. Requires [ScanConfig.customBaseUrl]; [configure] rejects
  /// the pair if it is missing.
  ///
  /// Pigeon enums cannot carry associated values, so the URL travels alongside
  /// the selector rather than inside it. The iOS SDK's own `Environment` does
  /// have an associated value — the bridge recombines the two into
  /// `.custom(baseUrl:frontendUrl:)`.
  ///
  /// Declared LAST so the existing wire values 0/1/2 keep their meaning.
  custom,
}

/// Android `NetworkScanStep`, in the order the steps run, but for the one added last.
/// iOS has no equivalent enum (it emits a free-text stage label string), so on
/// iOS [ScanProgress.currentStep]/[nextStep] are null and [label] is set.
enum ScanStep {
  setup,
  routerUpnp,
  connectivityTest,
  speedTest,
  publicIpFetch,
  gpsLocationFetch,
  traceroute,
  wifiCongestionTest,
  wifiDiscovery,
  connectionQualityTest,
  lanDiscovery,
  additionalData,
  resultSubmission,

  /// Reading the fibre box (ONT). It runs only when the scan is given a login for it, and this
  /// plugin has no option for one yet, so no scan started from Dart reports this step.
  /// Last in the list: the codec sends a step by its position, so the others keep theirs.
  ontReading,
}

/// Android `NetworkScanResultStatus`. (Source declares
/// ERROR_SUBMISSION_FAILED, SUCCESS — we keep our own order and map explicitly
/// in native code, never by index.)
enum ScanResultStatus {
  success,
  submissionFailed,
}

/// Normalized error category across both platforms.
enum ScanErrorKind {
  /// Non-fatal, per-step failure. Android `NetworkScanError`;
  /// iOS `scanServiceFailed(type:error:)`. The scan continues.
  perStep,

  /// Terminal submission failure. Android `scan()` Single.onError;
  /// iOS `scanFailed`.
  submission,

  /// iOS `scanCanceled()`. Android has no cancel in this fork.
  canceled,

  /// The scan was refused before it started because the device is on the wrong
  /// network (on 4G, or on another provider's Wi-Fi). Terminal:
  /// nothing was measured or submitted. Android `ScanPreconditionException`;
  /// iOS `ScanPreconditionError`. [ScanError.message] carries the English
  /// customer message; localise it in the host app by switching on this kind.
  ///
  /// Appended LAST: enums travel by index, so inserting earlier would be read
  /// as a different kind by an older or newer native binary.
  notAlWatani,
}

// ---------------------------------------------------------------------------
// DATA CLASSES
// ---------------------------------------------------------------------------

/// Flat configuration collapsing the Android 6-step builder and the iOS
/// `ScanMyNetConfiguration` into one message. The Android `Context` is supplied
/// by the plugin (applicationContext), so it is NOT a field here.
class ScanConfig {
  ScanConfig({
    required this.apiKey,
    this.userKey,
    this.appName,
    this.requestKey,
    this.environment,
  });

  /// MANDATORY on both. Android `ApiKey.apiKey`; iOS `configuration.apiKey`.
  String apiKey;

  /// The customer key. Reports are filed and searched by it, so set this one.
  ///
  /// Android `UserKey.userKey`, iOS `ScanMyNetConfiguration.requestKey` - the
  /// same field on the wire, `ReportParamDto.key` / `Report.key`. Each bridge
  /// used to read only its own name, so an app that set just this got the right
  /// key on Android and, on iOS, the native default that stands in for a missing
  /// requestKey - a 200 and a report id, filed against another customer. Both
  /// platforms now read this first.
  String? userKey;

  /// The embedding app's name, sent as the report's `app` field on both
  /// platforms. Android `AppName.appName`, iOS `ScanMyNetConfiguration.appName`.
  /// iOS had no way to carry it until SDK 1.1.11, and reported "ScanMyNet" for
  /// every host app instead.
  String? appName;

  /// Deprecated alias for [userKey], read only when [userKey] is unset.
  ///
  /// It fed iOS while [userKey] fed Android, though both end up in the report's
  /// `key`. Kept working so apps that set only this one keep working; new
  /// callers should set [userKey] instead.
  String? requestKey;

  /// Backend selector, honoured on both platforms. Null defaults to
  /// [ScanEnvironment.production].
  ScanEnvironment? environment;

  /// Pigeon schema version, set by the Dart layer. Native compares it against
  /// its own compiled-in constant and throws on mismatch — codecs are
  /// positional, so a skewed pair misreads fields silently rather than failing.
  ///
  /// Keep this field's POSITION stable when adding to this class: a stale native
  /// binary reads the version by index, and if a newly-inserted field shifted it,
  /// the mismatch check would read null and pass silently — defeating the very
  /// guard it exists to be. New fields go below.
  int? schemaVersion;

  /// Server root for [ScanEnvironment.custom] — e.g. `https://smn.example.com/`.
  /// Not an endpoint: each SDK still appends its own `/api/v1/…` paths, so the
  /// deployment must expose the same endpoint names ours does. The trailing
  /// slash is optional; native normalizes it.
  ///
  /// Ignored unless [environment] is [ScanEnvironment.custom].
  String? customBaseUrl;

  /// Report-viewer root for [ScanEnvironment.custom]. The backend returns a
  /// report's `verification_token` but not a usable viewer link, so the
  /// shareable URL is assembled client-side from this root plus the token.
  ///
  /// Optional — defaults to [customBaseUrl] when the same host serves both.
  String? customFrontendUrl;

  /// The customer's subscribed (package) speed in Mbps, when the host app knows
  /// it, so the report can rate the measured download speed against what the
  /// customer pays for: Good from 80% of it, Moderate from 50%.
  ///
  /// Optional. Without one the download speed is rated on fixed bands: Good above
  /// 30 Mbps, Moderate 15 to 30, Poor below 15. A value that cannot be a speed
  /// (zero, negative, NaN, infinite, above 100,000) is dropped by the native SDK
  /// rather than sent, because the backend refuses a report carrying one.
  /// Android `Build.packageSpeedMbps`, iOS `ScanMyNetConfiguration.packageSpeedMbps`.
  double? packageSpeedMbps;

  /// The provider's code for the customer's subscription package, when the host app knows it. The backend
  /// looks the package up and rates the download speed with that package's own limits, so the same speed
  /// can be Good on one package and Poor on another.
  ///
  /// Optional. Without a key, or with one the backend does not know, the package speed (if set) and then the
  /// fixed bands apply. The key is trimmed; a blank key is not sent. Not case sensitive.
  /// Android `Build.packageKey`, iOS `ScanMyNetConfiguration.packageKey`.
  String? packageKey;
}

/// Progress payload — superset of both platforms.
/// Android fills step/nextStep/percent/durationMs; iOS fills percent + label.
class ScanProgress {
  ScanProgress({
    required this.percent,
    this.currentStep,
    this.nextStep,
    this.label,
    this.durationMs,
    this.skippedReason,
  });

  /// 0..100. Native normalizes to this range.
  /// TODO(verify): Android `NetworkScanProgress.percent` is a Float documented
  /// as "percent of tests completed" — confirm 0..1 vs 0..100 and normalize in
  /// the Kotlin bridge to match iOS `scanProgress` (0..100).
  double percent;

  /// Android `NetworkScanProgress.currentStep`. Null on iOS.
  ScanStep? currentStep;

  /// Android `NetworkScanProgress.nextStep`. Null on iOS.
  ScanStep? nextStep;

  /// iOS stage label (`nextScanStarted(value)` / `serviceTriggered(log)`).
  /// Null on Android.
  String? label;

  /// Android `NetworkScanProgress.duration` (ms). Null on iOS.
  int? durationMs;

  /// Set when the step that just ended ran but had nothing to report, and says why in English.
  /// Today only the router step sets it: the router keeps UPnP off, so its make and model are
  /// not known. This is not an error and no [ScanError] comes with it. Null otherwise.
  String? skippedReason;
}

/// Terminal success. Android `ReportResponseDto.data`; iOS
/// `scanFinished(reportUrl:)`.
class ScanResult {
  ScanResult({
    required this.reportUrl,
    this.status,
    this.totalDurationMs,
    this.reportId,
    this.customerId,
    this.report,
  });

  /// The online report URL (Android value may carry a `verification_token`
  /// query param — leave parsing to Dart).
  String reportUrl;

  /// Android `NetworkScanResult.status`. iOS only emits on success -> SUCCESS.
  ScanResultStatus? status;

  /// Android `NetworkScanResult.duration` (total ms). Null on iOS.
  int? totalDurationMs;

  /// Backend report identifier. Lets you correlate a scan without parsing the
  /// JWT in [reportUrl]. Null on backends predating the payload.
  String? reportId;

  /// Subscriber/customer key the report was filed under.
  String? customerId;

  /// The full report payload. Null when the backend omitted it.
  ReportData? report;
}

/// Error payload. `Throwable`/`Error`/`HTTPURLResponse` are not channel-
/// encodable, so everything is flattened to primitives here.
class ScanError {
  ScanError({
    required this.kind,
    required this.message,
    this.step,
    this.serviceType,
  });

  ScanErrorKind kind;

  /// `Throwable.message` / `Error.localizedDescription` / raw response body.
  String message;

  /// Android `NetworkScanError.test` (per-step). Null on iOS.
  ScanStep? step;

  /// iOS `scanServiceFailed` type (`ServiceType.rawValue`). Null on Android.
  String? serviceType;
}

/// The "data persisted" payload — the full report submitted to the backend.
/// Android `DebugCallback` delivers a ~50-field `ReportParamDto`; rather than
/// re-model all 8 nested list types as Pigeon classes, we pass the SDK's
/// existing `ReportParamDto.toJson()` (Gson) string. iOS has no equivalent
/// debug callback, so this event does not fire on iOS.
/// TODO(decide): keep this event in v1, or defer richer typing to a later task.
class ScanReport {
  ScanReport({required this.reportJson});

  /// Android `ReportParamDto.toJson()`. Empty/unused on iOS.
  String reportJson;
}

// ---------------------------------------------------------------------------
// REPORT PAYLOAD (response) — mirrors POST /report/ `report` object.
//
// NOTE: this is the RESPONSE report. `ScanReport` above is the REQUEST payload
// that was submitted. They are different objects; do not merge them.
//
// Every field is nullable: sections are built from whatever the scan submitted,
// and several keys are absent entirely rather than null.
// ---------------------------------------------------------------------------

/// A `{quality, color}` pair. NOT the same shape as
/// [InternetSpeed.connectionQuality], which is a single-entry map.
class QualityColor {
  QualityColor({this.quality, this.color});
  String? quality;
  String? color;
}

/// A `{status, color}` roll-up pair.
class StatusColor {
  StatusColor({this.status, this.color});
  String? status;
  String? color;
}

/// A report alert. [alertType] is a String, never an enum — new members ship
/// without an API version bump. Branch on [alertType], never [alertValue].
class ReportAlert {
  ReportAlert({this.alertType, this.alertValue});
  String? alertType;
  String? alertValue;
}

/// A report recommendation. Field names differ from [ReportAlert]:
/// actions use `action_*`, alerts use `alert_*`.
class ReportAction {
  ReportAction({this.actionType, this.actionValue});
  String? actionType;
  String? actionValue;
}

class CustomerDetails {
  CustomerDetails({this.key, this.lastKnownPublicIp, this.lastKnownPublicIpDetails});
  String? key;
  String? lastKnownPublicIp;
  /// Capitalised keys (`Country`, `Region`, `ISP`). Passed through verbatim.
  Map<String, String>? lastKnownPublicIpDetails;
}

class SdkDetails {
  SdkDetails({
    this.start, this.duration, this.platform, this.app, this.routeThisSdk,
    this.userPublicUpAddress, this.gpsLatitude, this.gpsLongitude,
  });
  /// When the scan began, in **UTC** as `yyyy-MM-dd HH:mm:ss` (24-hour clock,
  /// no zone suffix), e.g. `2026-09-09 15:30:00`. Convert to local time for
  /// display. Before the fix (Android `tools:1.8` and the iOS framework bundled
  /// with SDK 1.3.0) this used a 12-hour clock with no AM/PM, so an afternoon scan
  /// arrived 12 hours early and cannot be told apart from a morning one; for
  /// those reports derive the start from the report's creation time minus
  /// [duration] instead.
  String? start;
  /// Seconds.
  int? duration;
  String? platform;
  String? app;
  String? routeThisSdk;
  String? userPublicUpAddress;
  double? gpsLatitude;
  double? gpsLongitude;
}

/// Mbps.
class RouterUsage {
  RouterUsage({this.networkUsageDown, this.networkUsageUp});
  double? networkUsageDown;
  double? networkUsageUp;
}

class InternetSpeed {
  InternetSpeed({
    this.networkSpeedDown, this.networkSpeedUp, this.currentNegotiatedLinkSpeed,
    this.maximumLinkSupportedByPhone, this.networkSpeedUpSegments,
    this.networkSpeedDownSegments, this.connectionQuality,
  });
  double? networkSpeedDown;
  double? networkSpeedUp;
  double? currentNegotiatedLinkSpeed;
  String? maximumLinkSupportedByPhone;
  List<double>? networkSpeedUpSegments;
  List<double>? networkSpeedDownSegments;
  /// SINGLE-ENTRY map keyed by the quality label, e.g. `{"good": "green"}`.
  /// NOT a [QualityColor] struct. Empty when [networkSpeedDown] is null.
  ///
  /// The backend rates the download speed, not the SDK: Good above 30 Mbps,
  /// Moderate 15 to 30, Poor below 15 - or, when [ScanConfig.packageSpeedMbps]
  /// was set, by the share of it delivered (Good from 80%, Moderate from 50%).
  /// A report stored earlier keeps the label it was given.
  Map<String, String>? connectionQuality;
}

class ServerConnectivityResult {
  ServerConnectivityResult({this.name, this.serverStatus});
  String? name;
  bool? serverStatus;
}

class PortCheckResult {
  PortCheckResult({this.port, this.portType, this.description, this.portStatus});
  int? port;
  String? portType;
  String? description;
  bool? portStatus;
}

class DnsLookupResult {
  DnsLookupResult({this.dnsIp, this.alias, this.reverseDns});
  String? dnsIp;
  String? alias;
  String? reverseDns;
}

/// The three entries do NOT share a type: [dnsLookup] is a list of alias
/// strings while its siblings are objects.
class ConnectivitySummary {
  ConnectivitySummary({this.serverConnectivity, this.portChecks, this.dnsLookup});
  StatusColor? serverConnectivity;
  StatusColor? portChecks;
  List<String>? dnsLookup;
}

/// Firewall / client isolation / multicast. [value] is the STRING
/// `"Enabled"` / `"Disabled"`, never a bool.
class ToggleState {
  ToggleState({this.value, this.color, this.status, this.alert});
  String? value;
  String? color;
  String? status;
  /// Single alert object, not a list. Null when no alert applies.
  ReportAlert? alert;
}

class BasicConnectivity {
  BasicConnectivity({
    this.ipAssignedViaDhcp, this.serverConnectivity, this.portChecks,
    this.dnsLookup, this.summary, this.blockedServers, this.blockedUdpPorts,
    this.blockedTcpPorts, this.firewall, this.clientIsolation, this.multicast,
  });
  bool? ipAssignedViaDhcp;
  List<ServerConnectivityResult>? serverConnectivity;
  List<PortCheckResult>? portChecks;
  List<DnsLookupResult>? dnsLookup;
  ConnectivitySummary? summary;
  /// Blocked server names (payload key `servers`).
  List<String>? blockedServers;
  /// Blocked UDP ports (payload key `udp`).
  List<int>? blockedUdpPorts;
  /// Blocked TCP ports (payload key `tcp`).
  List<int>? blockedTcpPorts;
  ToggleState? firewall;
  ToggleState? clientIsolation;
  ToggleState? multicast;
  // NOTE: the payload's `basic_connectivity.alerts` is always empty — real
  // alerts are promoted to ReportData.alerts. Deliberately not modelled.
}

/// Third-party (Fing) recognition. [recognition] is an open payload.
class DeviceRecognition {
  DeviceRecognition({this.mac, this.recognition});
  String? mac;
  Map<String, Object?>? recognition;
}

class LocalConnectedDevice {
  LocalConnectedDevice({
    this.deviceName, this.deviceIp, this.deviceMacAddress, this.manufacturer,
    this.packetsDropped, this.numPacketsSent, this.pingValues,
    this.isSubscriberPhone, this.averagePingTime, this.connectionQualityColor,
    this.isSubscriberRouter, this.deviceDetails,
  });
  String? deviceName;
  String? deviceIp;
  String? deviceMacAddress;
  String? manufacturer;
  double? packetsDropped;
  int? numPacketsSent;
  List<double>? pingValues;
  bool? isSubscriberPhone;
  /// `0` (not null) when [pingValues] is empty.
  double? averagePingTime;
  /// The server's rating: the worse of packet loss and [averagePingTime]. The ping
  /// counts only for a real ping series ([numPacketsSent] > 1); a device found only
  /// by the TCP sweep carries one connect time and is rated on loss alone.
  QualityColor? connectionQualityColor;
  bool? isSubscriberRouter;
  /// Null when device recognition did not run.
  DeviceRecognition? deviceDetails;
}

class CustomerRouterDetails {
  CustomerRouterDetails({
    this.make, this.model, this.encryption, this.protocols, this.mesh,
    this.routerIpAddress, this.routerMacAddress, this.manufacturer,
    this.hostname, this.modelDescription, this.modelNumber, this.friendlyName,
    this.deviceType, this.routerDetails,
  });
  String? make;
  String? model;
  String? encryption;
  String? protocols;
  String? mesh;
  String? routerIpAddress;
  String? routerMacAddress;
  String? manufacturer;
  String? hostname;
  String? modelDescription;
  String? modelNumber;
  String? friendlyName;
  String? deviceType;
  /// Present only when [routerMacAddress] is non-null.
  DeviceRecognition? routerDetails;
}

class OtherRouterDetail {
  OtherRouterDetail({this.ip, this.asn, this.owner});
  String? ip;
  /// Autonomous system number. Null for private hops and until the GeoLite2-ASN
  /// database is provisioned server-side.
  int? asn;
  /// `"Private"` for RFC-1918 addresses regardless of database state; null for
  /// public addresses until the ASN database is provisioned.
  String? owner;
}

class DoubleNat {
  DoubleNat({this.isDoubleNat, this.doubleNatHop});
  bool? isDoubleNat;
  List<String>? doubleNatHop;
}

class NetworkTopology {
  NetworkTopology({
    this.routerIpAddress, this.otherRouters, this.otherRoutersDetails,
    this.doubleNatDetected,
  });
  String? routerIpAddress;
  /// De-duplicated, ordered by first appearance across traceroute hops.
  List<String>? otherRouters;
  List<OtherRouterDetail>? otherRoutersDetails;
  /// Null means NO double NAT — the key is absent in that case, not false.
  DoubleNat? doubleNatDetected;
}

/// [frequency] is GHz. [signalStrength] is dBm (negative).
class WifiNetworkResult {
  WifiNetworkResult({
    this.ssid, this.ssidIp, this.bssid, this.encryption, this.frequency,
    this.wpsAvailability, this.signalStrength, this.numWifiChannels,
    this.channelWidth, this.currentChannel, this.isSubscriberSsid,
  });
  String? ssid;
  String? ssidIp;
  String? bssid;
  String? encryption;
  double? frequency;
  bool? wpsAvailability;
  int? signalStrength;
  int? numWifiChannels;
  int? channelWidth;
  int? currentChannel;
  bool? isSubscriberSsid;
}

/// [numPhoneWifiChannel] is the COUNT of congestion entries, not a channel
/// number — the channel is [phoneWifiChannel].
class UserConnection {
  UserConnection({
    this.phoneWifiFrequency, this.numPhoneWifiChannel,
    this.numNetworksOnChannel, this.phoneWifiChannel,
  });
  double? phoneWifiFrequency;
  int? numPhoneWifiChannel;
  int? numNetworksOnChannel;
  int? phoneWifiChannel;
}

/// [index] is a STRING in the payload, not an int.
class ChannelCongestion {
  ChannelCongestion({this.index, this.numNetworks});
  String? index;
  int? numNetworks;
}

class CongestionEnvironment {
  CongestionEnvironment({this.channelCongestion, this.surroundingWifiNetworks});
  List<ChannelCongestion>? channelCongestion;
  /// Excludes the subscriber's own SSID.
  List<WifiNetworkResult>? surroundingWifiNetworks;
}

class NetworkCongestion {
  NetworkCongestion({this.userConnection, this.environment});
  UserConnection? userConnection;
  CongestionEnvironment? environment;
}

/// [layerRanking] is the layer the portal's DNS config gives the server: 0 for the router (when a
/// router config exists), 1 or 2 as the admin set it, and 2 for a server with no config; a config
/// saved without a layer, or before layers were limited to 0-2, can give 3. The agent portal's
/// diagram groups servers by it, and the backend leaves layer 1 out of its "poor connection
/// outside the home" action. It is not a local / external flag.
///
/// The status the customer sees, for a screen of your own: [pingQuality] and [packetLossQuality] are
/// `excellent`, `good`, `moderate` or `poor`, or null when the backend cannot judge (a router that answered
/// nothing has no ping rating). [pingQualityColor] and [packetLossQualityColor] are the colour of each
/// (`green` for excellent and good, `yellow` for moderate, `red` for poor, null with no rating). The ping is
/// rated by the limits the provider sets in its dashboard for that server; packet loss uses fixed bands. Show
/// them as given; do not recompute them from [averagePingTime]. [connectionQualityColor] is the provider's own
/// threshold colour and is unchanged. The four are appended last: Pigeon codecs are positional.
class DnsQuality {
  DnsQuality({
    this.dnsName, this.dnsIp, this.packetsDropped, this.numPacketsSent,
    this.pingValues, this.isSubscriberRouter, this.jitter, this.averagePingTime,
    this.connectionQualityColor, this.layerRanking,
    this.pingQuality, this.packetLossQuality, this.pingQualityColor, this.packetLossQualityColor,
  });
  String? dnsName;
  String? dnsIp;
  double? packetsDropped;
  int? numPacketsSent;
  List<double>? pingValues;
  /// True for the subscriber's own router.
  bool? isSubscriberRouter;
  double? jitter;
  double? averagePingTime;
  QualityColor? connectionQualityColor;
  int? layerRanking;
  String? pingQuality;
  String? packetLossQuality;
  String? pingQualityColor;
  String? packetLossQualityColor;
}

/// [rttValues] are integers in milliseconds.
class TracerouteHop {
  TracerouteHop({this.dnsIp, this.dnsName, this.rttValues});
  String? dnsIp;
  String? dnsName;
  List<int>? rttValues;
}

class TracerouteEntry {
  TracerouteEntry({this.dnsDestinationIp, this.hops});
  String? dnsDestinationIp;
  List<TracerouteHop>? hops;
}

/// What the customer is advised to do after a scan: one of the backend's recommended actions.
///
/// [ReportData.recommendedActions] lists them most urgent first (the report page shows the first). Each text
/// comes in every language the backend has, keyed by language code (`en`, `ar`), so an app picks one and needs
/// no copy of its own; fall back to `en` when the language it wants is missing. [key] is a stable identifier
/// (`delay_and_loss`, `weak_wifi_with_loss`, ...): branch on it, never on a text. [priority] is 1 (most urgent)
/// to 3. [technicalState] is a short English description for support staff, not for the customer.
class RecommendedAction {
  RecommendedAction({
    this.key, this.priority, this.technicalState, this.title, this.message, this.recommendedAction,
  });
  String? key;
  int? priority;
  String? technicalState;
  Map<String, String>? title;
  Map<String, String>? message;
  Map<String, String>? recommendedAction;
}

/// The full report payload. Mirrors the FE contract and evolves with it — this
/// is NOT a stable versioned schema.
class ReportData {
  ReportData({
    this.customerDetails, this.sdkDetails, this.routerUsageDuringScan,
    this.customerInternetSpeed, this.basicConnectivity,
    this.localConnectedDevices, this.customerRouterDetails, this.networkTopology,
    this.userWifiNetwork, this.networkCongestion, this.connectionQuality,
    this.traceroute, this.alerts, this.actions, this.incompleteAnalysis,
    this.recommendedActions, this.noInstructions,
  });
  CustomerDetails? customerDetails;
  SdkDetails? sdkDetails;
  RouterUsage? routerUsageDuringScan;
  InternetSpeed? customerInternetSpeed;
  BasicConnectivity? basicConnectivity;
  List<LocalConnectedDevice>? localConnectedDevices;
  CustomerRouterDetails? customerRouterDetails;
  NetworkTopology? networkTopology;
  WifiNetworkResult? userWifiNetwork;
  NetworkCongestion? networkCongestion;
  List<DnsQuality>? connectionQuality;
  List<TracerouteEntry>? traceroute;
  List<ReportAlert>? alerts;
  List<ReportAction>? actions;
  /// True when both `missing_upnp` and `incomplete_speed_test` fired — present
  /// the scan as unreliable.
  bool? incompleteAnalysis;
  /// The customer's advice, most urgent first; empty when the scan found nothing to act on. Null from an
  /// older backend.
  List<RecommendedAction>? recommendedActions;
  /// "No instructions" by language (`en`, `ar`) when the overall status is Good and there is no action to show,
  /// else null. Show it in place of the advice. An action is never hidden by a Good status.
  Map<String, String>? noInstructions;
}

// ---------------------------------------------------------------------------
// HOST API (Dart -> Native commands)
// ---------------------------------------------------------------------------

@HostApi()
abstract class ScanHostApi {
  /// Android: builds `NetworkScan` via the step-builder, wiring the 4 callbacks
  /// to [ScanFlutterApi], but does NOT subscribe yet.
  /// iOS: constructs `ScanMyNetManager(configuration:)` and assigns the
  /// delegate bridge. (init + config are fused on iOS.)
  void configure(ScanConfig config);

  /// Android: subscribes to `NetworkScan.scan()` (RxJava Single) on
  /// Schedulers.io and forwards onSuccess/onError to [ScanFlutterApi].
  /// iOS: calls `ScanMyNetManager.start()`.
  ///
  /// Intentionally NOT @async: the long-running result is delivered through
  /// [ScanFlutterApi] (onFinished / onError), not a Future. This also avoids
  /// double-delivery, since the result arrives via both the Rx Single AND the
  /// ResultCallback on Android.
  void startScan();

  /// iOS `ScanMyNetManager.cancel()`. Android has NO cancel in this fork.
  /// TODO: decide Android behavior — best-effort dispose of the Rx
  /// CompositeDisposable, or throw FlutterError("UNSUPPORTED").
  void cancel();
}

// ---------------------------------------------------------------------------
// FLUTTER API (Native -> Dart callbacks)
// ---------------------------------------------------------------------------

@FlutterApi()
abstract class ScanFlutterApi {
  /// Scan started. Android: first step (SETUP). iOS: `scanStarted()`.
  void onStarted();

  /// Per-step progress. Android `ProgressCallback.onProgress`; iOS
  /// `scanProgress` / `nextScanStarted`.
  void onProgress(ScanProgress progress);

  /// Scan complete + report submitted. Android `ResultCallback`/Single success;
  /// iOS `scanFinished(reportUrl:)`. (complete and dataPersisted are fused on
  /// iOS into this single event.)
  void onFinished(ScanResult result);

  /// "dataPersisted": the full submitted report payload. Android
  /// `DebugCallback.onResult` (ReportParamDto JSON). Does not fire on iOS.
  void onDataPersisted(ScanReport report);

  /// Any error state — per-step (non-fatal) or terminal submission failure.
  void onError(ScanError error);

  /// Scan canceled. iOS `scanCanceled()`. Never fires on Android (no cancel).
  void onCanceled();
}

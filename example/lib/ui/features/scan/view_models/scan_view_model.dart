import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:scanmynet_sdk/scanmynet_sdk.dart';
import 'package:scanmynet_sdk_example/domain/models/scan_ui_state.dart';

/// The speed the customer pays for, from what was typed into the optional field.
///
/// `null` for anything that is not a positive, finite number (empty, "abc", 0, "-5"): the
/// native SDK drops such a value too, and without a package the report rates the speed on
/// the fixed bands.
double? parsePackageSpeed(String text) {
  final value = double.tryParse(text.trim());
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

/// The package key typed in the field, trimmed, or null for none. The native SDK trims and drops a blank
/// key as well; this keeps the app's own state honest.
String? parsePackageKey(String text) {
  final key = text.trim();
  return key.isEmpty ? null : key;
}

/// What the customer is told when a scan is refused for not being on an Al-Watani
/// network. The SDK's `error.message` is the English; this is the Arabic draft from its README.
const notAlWataniArabic =
    'أنت غير متصل بشبكة الوطني. يرجى الاتصال بشبكة Wi-Fi الخاصة بالوطني وإعادة إجراء الفحص.';

/// Owns scan state and orchestrates the [ScanmynetSdk].
///
/// Subscribes to the SDK's [ScanEvent] stream and translates each event into an
/// immutable [ScanUiState] snapshot for the view. The view never touches the
/// SDK directly.
class ScanViewModel extends ChangeNotifier {
  ScanViewModel({
    required String apiKey,
    required String requestKey,
    required String appName,
    required ScanEnvironment environment,
    ScanmynetSdk? sdk,
  }) : _apiKey = apiKey,
       _requestKey = requestKey,
       _appName = appName,

       _environment = environment,
       _sdk = sdk ?? ScanmynetSdk() {
    _subscription = _sdk.events.listen(_onEvent);
  }

  final ScanmynetSdk _sdk;
  final String _apiKey;
  final String _requestKey;
  final String _appName;
  ScanEnvironment _environment;
  String _customBaseUrl = '';
  double? _packageSpeedMbps;
  String? _packageKey;
  late final StreamSubscription<ScanEvent> _subscription;

  ScanUiState _state = ScanUiState.idle;
  ScanUiState get state => _state;

  /// Currently selected target environment.
  ScanEnvironment get environment => _environment;

  /// Server root used when [environment] is [ScanEnvironment.custom]; empty
  /// otherwise. The example serves the report viewer from the same host, so it
  /// leaves `customFrontendUrl` unset.
  String get customBaseUrl => _customBaseUrl;

  /// Switches the target environment (ignored mid-scan).
  void selectEnvironment(ScanEnvironment env) {
    if (_state.isRunning || env == _environment) return;
    _environment = env;
    notifyListeners();
  }

  /// Sets the self-hosted server root (ignored mid-scan). Does not notify — the
  /// value comes from a `TextField` that already holds its own text.
  void setCustomBaseUrl(String url) {
    if (_state.isRunning) return;
    _customBaseUrl = url;
  }

  /// The customer's subscribed speed in Mbps, or null for none (ignored mid-scan).
  double? get packageSpeedMbps => _packageSpeedMbps;

  /// Sets the optional package speed from the text field. Does not notify — the value
  /// comes from a `TextField` that already holds its own text.
  void setPackageSpeed(String text) {
    if (_state.isRunning) return;
    _packageSpeedMbps = parsePackageSpeed(text);
  }

  /// The package key typed in the field, or null for none.
  String? get packageKey => _packageKey;

  /// Sets the optional package key from the text field (ignored mid-scan). Does not notify.
  void setPackageKey(String text) {
    if (_state.isRunning) return;
    _packageKey = parsePackageKey(text);
  }

  /// Rolling, timestamped feed of native scan events — useful for diagnosing
  /// where a scan stalls (e.g. the SDK pausing on the traceroute step). Capped
  /// so it can't grow unbounded during a long scan.
  static const _maxLogLines = 300;
  final List<String> _logs = <String>[];
  List<String> get logs => List.unmodifiable(_logs);

  void _log(String message) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
    _logs.add('$stamp  $message');
    if (_logs.length > _maxLogLines) _logs.removeAt(0);
    notifyListeners();
  }

  void _emit(ScanUiState next) {
    _state = next;
    notifyListeners();
  }

  /// Configures the SDK for [customerKey] against the selected [environment] and
  /// starts a scan. Progress and the final result arrive asynchronously on the
  /// SDK's event stream.
  Future<void> start({required String customerKey}) async {
    if (_state.isRunning) return;

    _logs.clear();
    _log('requesting location permission…');

    // Request permission before changing UI state so the system dialog appears
    // on the idle screen, not mid-scan. WiFi/router/GPS details require location
    // at runtime — without it Android anonymizes SSID/BSSID/make/model.
    final status = await Permission.location.request();
    _log('location permission: ${status.name}');
    if (!status.isGranted) {
      _emit(
        const ScanUiState(
          phase: ScanPhase.failed,
          errorMessage:
              'Location permission is required to read WiFi and router details.',
        ),
      );
      return;
    }

    _emit(const ScanUiState(phase: ScanPhase.running, stepLabel: 'starting…'));

    try {
      final isCustom = _environment == ScanEnvironment.custom;
      _log(
        'configure (env: ${_environment.name}'
        '${isCustom ? ' -> $_customBaseUrl' : ''})',
      );
      await _sdk.configure(
        ScanConfig(
          apiKey: _apiKey,
          requestKey: _requestKey,
          userKey: customerKey,
          appName: _appName,
          environment: _environment,
          customBaseUrl: isCustom ? _customBaseUrl : null,
          packageSpeedMbps: _packageSpeedMbps,
          packageKey: _packageKey,
        ),
      );
      _log('startScan()');
      await _sdk.startScan();
    } catch (e) {
      _log('exception: $e');
      _emit(ScanUiState(phase: ScanPhase.failed, errorMessage: e.toString()));
    }
  }

  /// Cancels an in-flight scan. iOS supports this (the SDK stops its services
  /// and emits `onCanceled`); on Android it is best-effort. Useful to recover
  /// from a step that stalls — e.g. the traceroute waiting on an unreachable
  /// host.
  Future<void> cancel() async {
    if (!_state.isRunning) return;
    _log('cancel() requested');
    await _sdk.cancel();
  }

  /// Maps a native [ScanEvent] onto the UI state.
  void _onEvent(ScanEvent event) {
    switch (event) {
      case ScanStarted():
        _log('▶ started');
        _emit(_state.copyWith(phase: ScanPhase.running, stepLabel: 'started'));
      case ScanProgressed(:final progress):
        // Cancelling emits a trailing 0% progress event, so without this a
        // cancel that had in fact worked flipped the UI straight back to
        // "Scanning...". Nothing legitimate is dropped: start() sets the
        // running phase before the SDK is called, so the first progress event
        // - which arrives before ScanStarted - still lands.
        if (!_state.isRunning) break;
        final detail = progress.currentStep?.name ?? progress.label ?? '';
        _log('· ${progress.percent.toStringAsFixed(0)}% $detail'.trimRight());
        final skippedReason = progress.skippedReason;
        if (skippedReason != null) _log('↷ skipped: $skippedReason');
        _emit(
          _state.copyWith(
            phase: ScanPhase.running,
            percent: progress.percent,
            stepLabel: progress.currentStep?.name ?? progress.label,
          ),
        );
      case ScanCompleted(:final result):
        _log('✓ finished: ${result.reportUrl}'
            '${result.report != null ? ' (+report payload)' : ''}');
        final raw = result.reportUrl;
        _emit(
          ScanUiState(
            phase: ScanPhase.finished,
            percent: 100,
            reportUrl: raw.isEmpty ? null : raw,
            report: result.report,
          ),
        );
      case ScanFailed(:final error):
        // Per-step errors are non-fatal and the scan continues; only a terminal
        // submission failure should fail the UI.
        _log('✕ error[${error.kind.name}]'
            '${error.serviceType != null ? ' ${error.serviceType}' : ''}: '
            '${error.message}');
        // `submission` and `notAlWatani` end the scan; the other kinds are per-step.
        if (error.kind == ScanErrorKind.submission) {
          _emit(
            ScanUiState(
              phase: ScanPhase.failed,
              percent: _state.percent,
              errorMessage: error.message,
            ),
          );
        } else if (error.kind == ScanErrorKind.notAlWatani) {
          _emit(
            ScanUiState(
              phase: ScanPhase.failed,
              percent: _state.percent,
              errorMessage: '${error.message}\n\n$notAlWataniArabic',
            ),
          );
        }
      case ScanCanceled():
        _log('canceled');
        _emit(ScanUiState.idle);
      case ScanDataPersisted():
        // The full submitted report JSON (Android only); not surfaced here.
        _log('data persisted');
        break;
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    _sdk.dispose();
    super.dispose();
  }
}

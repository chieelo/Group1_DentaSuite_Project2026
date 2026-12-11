import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:dentasuite/config/app_config.dart';

enum NetworkStatus { checking, online, noNetwork, serverUnreachable }

class ConnectivityService extends ChangeNotifier {
  ConnectivityService._();

  static final ConnectivityService instance = ConnectivityService._();

  static const Duration _probeTimeout = Duration(seconds: 6);
  static const Duration _autoRetryInterval = Duration(seconds: 8);

  final Connectivity _connectivity = Connectivity();
  final http.Client _probeClient = http.Client();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _autoRetryTimer;
  Future<bool>? _inFlight;
  bool _initialized = false;

  NetworkStatus _status = NetworkStatus.checking;

  NetworkStatus get status => _status;

  bool get isOffline =>
      _status == NetworkStatus.noNetwork ||
      _status == NetworkStatus.serverUnreachable;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _subscription = _connectivity.onConnectivityChanged.listen((_) {
      recheck();
    });

    await recheck();
  }

  Future<bool> recheck() {
    return _inFlight ??= _runCheck().whenComplete(() => _inFlight = null);
  }

  void reportSuccess() {
    if (_status != NetworkStatus.online) {
      _setStatus(NetworkStatus.online);
    }
  }

  void reportFailure() {
    recheck();
  }

  Future<bool> _runCheck() async {
    List<ConnectivityResult> results;

    try {
      results = await _connectivity.checkConnectivity();
    } catch (_) {
      results = const [ConnectivityResult.other];
    }

    final hasNetwork = results.any((r) => r != ConnectivityResult.none);

    if (!hasNetwork) {
      _setStatus(NetworkStatus.noNetwork);
      return false;
    }

    if (kIsWeb) {
      _setStatus(NetworkStatus.online);
      return true;
    }

    final reachable = await _canReachServer();

    _setStatus(
      reachable ? NetworkStatus.online : NetworkStatus.serverUnreachable,
    );

    return reachable;
  }

  Future<bool> _canReachServer() async {
    try {
      await _probeClient
          .head(Uri.parse(AppConfig.baseUrl))
          .timeout(_probeTimeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _setStatus(NetworkStatus next) {
    if (next == _status) return;

    _status = next;

    if (isOffline) {
      _autoRetryTimer ??= Timer.periodic(
        _autoRetryInterval,
        (_) => recheck(),
      );
    } else {
      _autoRetryTimer?.cancel();
      _autoRetryTimer = null;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _autoRetryTimer?.cancel();
    _probeClient.close();
    super.dispose();
  }
}
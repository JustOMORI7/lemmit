import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tracks whether the device has any network transport available.
///
/// This is advisory only: the API layer still reports real request failures.
class ConnectivityController extends ChangeNotifier {
  ConnectivityController({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<dynamic>? _subscription;
  bool _online = true;
  bool _onWifi = false;
  bool _started = false;

  bool get online => _online;
  bool get offline => !_online;
  bool get onWifi => _onWifi;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      final results = await _connectivity.checkConnectivity();
      _update(results);
    } on Object {
      // Assume online; real requests will surface any failure.
    }
    _subscription = _connectivity.onConnectivityChanged.listen(
      _update,
      onError: (_) {},
    );
  }

  void _update(dynamic results) {
    final list = results is List ? results : <dynamic>[results];
    final online = list.isNotEmpty && !list.contains(ConnectivityResult.none);
    final onWifi = list.contains(ConnectivityResult.wifi) ||
        list.contains(ConnectivityResult.ethernet);
    if (online == _online && onWifi == _onWifi) return;
    _online = online;
    _onWifi = onWifi;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

import 'package:flutter/foundation.dart';

/// A ChangeNotifier that ignores notifications after disposal.
///
/// Controllers perform asynchronous work; this prevents late network
/// completions from calling notifyListeners on a disposed widget tree.
abstract class BaseController extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @protected
  void notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Background tap handler. Must be a top-level function; the payload is
/// recovered on launch via `getNotificationLaunchDetails`.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse details) {}

/// Thin wrapper around flutter_local_notifications.
///
/// Payloads are route hints: `'inbox'` and `'chat'`. Taps are exposed through
/// [taps] so the shell can switch tabs; a tap that launched the app is kept
/// in [takePendingPayload] for the shell to consume on start.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _taps = StreamController<String>.broadcast();

  bool _initialized = false;
  String? _pendingPayload;

  Stream<String> get taps => _taps.stream;

  String? takePendingPayload() {
    final payload = _pendingPayload;
    _pendingPayload = null;
    return payload;
  }

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          if (!_taps.hasListener) {
            _pendingPayload = payload;
          }
          _taps.add(payload);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final payload = launch?.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        _pendingPayload = payload;
      }
    } on Object {
      // Launch details are best effort.
    }
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    try {
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    const channel = AndroidNotificationDetails(
      'lemmit_updates',
      'Updates',
      channelDescription: 'Replies, mentions and private messages',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: channel),
      payload: payload,
    );
  }

  Future<void> test() => show(
        id: 9999,
        title: 'lemmit notifications',
        body: 'Test notification — everything is working.',
        payload: 'inbox',
      );

  void dispose() {
    _taps.close();
  }
}

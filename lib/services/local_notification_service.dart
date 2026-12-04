import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _supportedPlatform = false;
  bool _permissionGranted = false;
  int _notificationId = 0;

  bool get permissionGranted => _permissionGranted;
  bool get permissionResolved => _initialized && _supportedPlatform;

  Future<void> initialize() async {
    InitializationSettings? settings;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        settings = const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        );
        break;
      case TargetPlatform.iOS:
        settings = const InitializationSettings(
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        );
        break;
      default:
        _initialized = true;
        return;
    }

    _supportedPlatform = true;
    final initialized = await _plugin.initialize(settings: settings);
    if (initialized != true) {
      throw StateError('Inisialisasi notifikasi lokal gagal.');
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      _permissionGranted =
          await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    } else {
      _permissionGranted =
          await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: false, sound: true) ??
          false;
    }

    _initialized = true;
  }

  Future<void> showAlert(String body) async {
    if (!_initialized) {
      throw StateError('Layanan notifikasi belum diinisialisasi.');
    }
    if (!_supportedPlatform || !_permissionGranted) return;

    await _plugin.show(
      id: _notificationId++,
      title: 'Peringatan Monitoring',
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'sensor_alerts',
          'Peringatan Sensor',
          channelDescription: 'Peringatan kondisi sensor tanaman.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }
}

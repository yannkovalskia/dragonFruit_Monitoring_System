import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/sensor_alert.dart';
import '../models/sensor_reading.dart';
import '../services/local_notification_service.dart';
import '../services/monitoring_service.dart';
import '../theme/dashboard_theme.dart';
import '../widgets/dashboard_components.dart';
import 'trends_page.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({super.key, this.monitoringStream});

  final Stream<DatabaseEvent>? monitoringStream;

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage> {
  static const List<String> _tabs = [
    'Monitoring',
    'Trends',
    'Deteksi IR',
    'Settings',
  ];

  static const List<IconData> _tabIcons = [
    Icons.grid_view_rounded,
    Icons.analytics_outlined,
    Icons.sensors_outlined,
    Icons.tune_rounded,
  ];

  late final StreamSubscription<DatabaseEvent> _subscription;
  final List<SensorReading> _history = [];
  final SensorAlertTracker _alertTracker = SensorAlertTracker();
  Map<String, dynamic>? _sensor;
  List<ActiveSensorAlert> _activeAlerts = const [];
  DateTime? _lastUpdate;
  Object? _streamError;
  Object? _notificationError;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    final stream =
        widget.monitoringStream ?? MonitoringService().monitoringStream;
    _subscription = stream.listen(_handleEvent, onError: _handleError);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _handleEvent(DatabaseEvent event) {
    final value = event.snapshot.value;
    if (value != null && value is! Map) {
      _handleError(
        const FormatException('Data Firebase monitoring harus berupa objek.'),
      );
      return;
    }

    final Map<String, dynamic>? sensor;
    if (value == null) {
      sensor = null;
    } else {
      sensor = {
        for (final entry in (value as Map).entries)
          if (entry.key is String) entry.key as String: entry.value,
      };
    }

    if (!mounted) return;
    final updateTime = DateTime.now();
    SensorReading? reading;
    SensorAlertUpdate? alertUpdate;
    if (sensor != null) {
      reading = SensorReading.fromMap(sensor, timestamp: updateTime);
      alertUpdate = _alertTracker.update(reading);
    }

    setState(() {
      _sensor = sensor;
      _lastUpdate = updateTime;
      _streamError = null;
      if (alertUpdate != null) {
        _activeAlerts = alertUpdate.activeAlerts;
      }

      if (reading != null) {
        final shouldRecord =
            _history.isEmpty ||
            !_history.last.hasSameValues(reading) ||
            reading.timestamp.difference(_history.last.timestamp).inSeconds >=
                3;
        if (shouldRecord) {
          _history.add(reading);
          if (_history.length > 60) {
            _history.removeAt(0);
          }
        }
      }
    });

    if (alertUpdate != null && alertUpdate.newlyActiveAlerts.isNotEmpty) {
      unawaited(_showAlertNotification(alertUpdate.notificationBody));
    }
  }

  Future<void> _showAlertNotification(String body) async {
    try {
      await LocalNotificationService.instance.showAlert(body);
    } on PlatformException catch (error, stackTrace) {
      _handleNotificationError(error, stackTrace);
    } on MissingPluginException catch (error, stackTrace) {
      _handleNotificationError(error, stackTrace);
    } on StateError catch (error, stackTrace) {
      _handleNotificationError(error, stackTrace);
    }
  }

  void _handleNotificationError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local notifications',
      ),
    );
    if (!mounted) return;
    setState(() => _notificationError = error);
  }

  void _handleError(Object error, [StackTrace? stackTrace]) {
    if (!mounted) return;
    setState(() => _streamError = error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dashboardBackground,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _buildMonitoringDashboard(),
            TrendsPage(
              readings: _history,
              latestSensor: _sensor,
              lastUpdate: _lastUpdate,
              hasError: _streamError != null,
            ),
            _buildIrPage(),
            const DashboardPlaceholder(
              icon: Icons.tune_rounded,
              title: 'Settings',
              message: 'Pengaturan perangkat belum tersedia.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
        },
        backgroundColor: dashboardBackground,
        indicatorColor: const Color(0xFFE5F0E9),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (var index = 0; index < _tabs.length; index++)
            NavigationDestination(
              icon: Icon(_tabIcons[index]),
              label: _tabs[index],
            ),
        ],
      ),
    );
  }

  Widget _buildMonitoringDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardHeader(
            connected: _lastUpdate != null && _streamError == null,
            hasError: _streamError != null,
            lastUpdate: _lastUpdate,
            onProfileTap: _showDeviceInfo,
          ),
          const SizedBox(height: 18),
          SystemStatusCard(
            sensor: _sensor,
            lastUpdate: _lastUpdate,
            hasError: _streamError != null,
          ),
          if (_activeAlerts.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildActiveAlerts(),
          ],
          if (_streamError != null) ...[
            const SizedBox(height: 10),
            const Text(
              'Gagal membaca data Firebase.',
              style: TextStyle(color: Color(0xFF9A4D00), fontSize: 13),
            ),
          ],
          if (_notificationError != null) ...[
            const SizedBox(height: 8),
            const Text(
              'Notifikasi lokal gagal ditampilkan.',
              style: TextStyle(color: Color(0xFF9A4D00), fontSize: 13),
            ),
          ],
          if (LocalNotificationService.instance.permissionResolved &&
              !LocalNotificationService.instance.permissionGranted) ...[
            const SizedBox(height: 8),
            const Text(
              'Izin notifikasi belum diberikan; alert tetap terlihat pada dashboard.',
              style: TextStyle(color: Color(0xFF9A4D00), fontSize: 13),
            ),
          ],
          const SizedBox(height: 20),
          _buildSensorGrid(),
          const SizedBox(height: 20),
          IrSection(irValue: _sensor?['ir']),
        ],
      ),
    );
  }

  Widget _buildActiveAlerts() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFF0D18A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFF9A5700)),
              SizedBox(width: 8),
              Text(
                'Alert sensor aktif',
                style: TextStyle(
                  color: Color(0xFF704000),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final alert in _activeAlerts)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                alert.message,
                style: const TextStyle(color: Color(0xFF704000), fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSensorGrid() {
    final temperature = _sensor?['suhu'];
    final humidity = _sensor?['kelembapanUdara'];
    final light = _sensor?['ldr'];
    final soil = _sensor?['soilMoisture'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SensorMetricCard(
              width: cardWidth,
              title: 'Suhu Udara',
              identifier: 'DHT22 • SUHU',
              value: _formatValue(temperature),
              unit: '°C',
              status: _rangeStatus(temperature, 24, 28),
              statusColor: _rangeColor(temperature, 24, 28),
            ),
            SensorMetricCard(
              width: cardWidth,
              title: 'Kelembapan Udara',
              identifier: 'DHT22 • KELEMBAPAN',
              value: _formatValue(humidity),
              unit: '%',
              status: _rangeStatus(humidity, 60, 75),
              statusColor: _rangeColor(humidity, 60, 75),
            ),
            SensorMetricCard(
              width: cardWidth,
              title: 'Intensitas Cahaya',
              identifier: 'LDR DIGITAL',
              value: light == null ? '—' : (light == 0 ? 'Terang' : 'Gelap'),
              status: light == null ? 'Menunggu data' : 'Status digital',
              statusColor: light == null
                  ? dashboardGreen
                  : (light == 0 ? dashboardGreen : const Color(0xFF9A5700)),
              compactValue: true,
            ),
            SensorMetricCard(
              width: cardWidth,
              title: 'Kelembapan Tanah',
              identifier: 'SOIL MOISTURE',
              value: _formatValue(soil),
              unit: soil == null ? '' : 'ADC',
              status: soil == null ? 'Menunggu data' : 'Nilai ADC mentah',
              statusColor: dashboardGreen,
            ),
          ],
        );
      },
    );
  }

  Widget _buildIrPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: IrSection(irValue: _sensor?['ir']),
    );
  }

  void _showDeviceInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Perangkat monitoring'),
        content: Text(
          'DragonFruit Monitoring System\n'
          'Firebase: ${_lastUpdate == null ? 'Menunggu koneksi' : 'Terhubung'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  static String _formatValue(Object? value) {
    if (value == null) return '—';
    return value.toString();
  }

  static double? _numericValue(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static String _rangeStatus(Object? value, double minimum, double maximum) {
    if (value == null) return 'Menunggu data';
    final numericValue = _numericValue(value);
    if (numericValue == null) return 'Data tidak valid';
    return numericValue >= minimum && numericValue <= maximum
        ? 'Normal'
        : 'Perlu perhatian';
  }

  static Color _rangeColor(Object? value, double minimum, double maximum) {
    if (value == null) return dashboardGreen;
    final numericValue = _numericValue(value);
    if (numericValue != null &&
        numericValue >= minimum &&
        numericValue <= maximum) {
      return dashboardGreen;
    }
    return const Color(0xFF9A5700);
  }
}

class DashboardPlaceholder extends StatelessWidget {
  const DashboardPlaceholder({
    required this.icon,
    required this.title,
    required this.message,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: dashboardGreen),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Color(0xFF182235),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF5C667A),
                fontFamily: 'serif',
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

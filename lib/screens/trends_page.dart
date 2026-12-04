import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../models/sensor_reading.dart';
import '../services/monitoring_service.dart';
import '../theme/dashboard_theme.dart';
import '../widgets/sensor_trend_chart.dart';

class TrendsPage extends StatefulWidget {
  const TrendsPage({
    super.key,
    this.readings,
    this.latestSensor,
    this.lastUpdate,
    this.hasError = false,
    this.monitoringStream,
  });

  final List<SensorReading>? readings;
  final Map<String, dynamic>? latestSensor;
  final DateTime? lastUpdate;
  final bool hasError;
  final Stream<DatabaseEvent>? monitoringStream;

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  StreamSubscription<DatabaseEvent>? _subscription;
  late final List<SensorReading> _internalReadings;
  Map<String, dynamic>? _currentSensor;
  DateTime? _currentLastUpdate;
  bool _currentHasError = false;

  SensorType _selectedSensor = SensorType.suhu;

  @override
  void initState() {
    super.initState();
    _internalReadings = widget.readings != null
        ? List<SensorReading>.from(widget.readings!)
        : <SensorReading>[];
    _currentSensor = widget.latestSensor;
    _currentLastUpdate = widget.lastUpdate;
    _currentHasError = widget.hasError;

    // If no external readings list provided, listen directly to the service stream
    if (widget.readings == null) {
      final stream =
          widget.monitoringStream ?? MonitoringService().monitoringStream;
      _subscription = stream.listen(_handleEvent, onError: _handleError);
    }
  }

  @override
  void didUpdateWidget(covariant TrendsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _currentSensor = widget.latestSensor ?? _currentSensor;
    _currentLastUpdate = widget.lastUpdate ?? _currentLastUpdate;
    _currentHasError = widget.hasError;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _handleEvent(DatabaseEvent event) {
    final value = event.snapshot.value;
    if (value != null && value is! Map) return;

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
    setState(() {
      _currentSensor = sensor;
      _currentLastUpdate = DateTime.now();
      _currentHasError = false;

      if (sensor != null) {
        final reading = SensorReading.fromMap(
          sensor,
          timestamp: _currentLastUpdate,
        );
        final shouldRecord = _internalReadings.isEmpty ||
            !_internalReadings.last.hasSameValues(reading) ||
            reading.timestamp
                    .difference(_internalReadings.last.timestamp)
                    .inSeconds >=
                3;
        if (shouldRecord) {
          _internalReadings.add(reading);
          if (_internalReadings.length > 60) {
            _internalReadings.removeAt(0);
          }
        }
      }
    });
  }

  void _handleError(Object error) {
    if (!mounted) return;
    setState(() => _currentHasError = true);
  }

  List<SensorReading> get _effectiveReadings =>
      widget.readings ?? _internalReadings;

  @override
  Widget build(BuildContext context) {
    final readings = _effectiveReadings;
    final stats = SensorStatistics.fromReadings(readings, _selectedSensor);
    final isConnected = _currentLastUpdate != null && !_currentHasError;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(isConnected),
          const SizedBox(height: 16),
          _buildSensorSelector(),
          const SizedBox(height: 16),
          if (readings.isEmpty) ...[
            _buildEmptyState(),
          ] else ...[
            _buildChartSection(readings, stats),
            const SizedBox(height: 16),
            _buildStatisticsCards(stats),
            const SizedBox(height: 16),
            _buildFirebaseLimitationInfo(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(bool isConnected) {
    final statusColor = isConnected ? dashboardGreen : const Color(0xFF9A5700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _currentHasError
                    ? 'STREAM ERROR'
                    : isConnected
                        ? 'REALTIME STREAM • AKTIF'
                        : 'STREAM • MENUNGGU DATA',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: statusColor,
                  fontFamily: 'serif',
                  fontSize: 12,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F2EB),
                borderRadius: BorderRadius.circular(3),
              ),
              child: const Text(
                'FIREBASE RTDB',
                style: TextStyle(
                  color: dashboardGreen,
                  fontFamily: 'serif',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Tren Riwayat Sensor',
          style: TextStyle(
            color: Color(0xFF182235),
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.history, size: 14, color: Color(0xFF53617A)),
            const SizedBox(width: 5),
            Text(
              _currentLastUpdate == null
                  ? 'Menunggu pembaruan pertama'
                  : 'Update terakhir: ${_formatClock(_currentLastUpdate!)}',
              style: const TextStyle(
                color: Color(0xFF53617A),
                fontFamily: 'serif',
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSensorSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SensorType.values.map((sensor) {
        final isSelected = _selectedSensor == sensor;
        return ChoiceChip(
          avatar: Icon(
            sensor.icon,
            size: 16,
            color: isSelected ? Colors.white : sensor.color,
          ),
          label: Text(sensor.shortName),
          labelStyle: TextStyle(
            fontFamily: 'serif',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xFF182235),
          ),
          selected: isSelected,
          selectedColor: sensor.color,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: BorderSide(
              color: isSelected ? sensor.color : const Color(0xFFE5E9FF),
            ),
          ),
          onSelected: (selected) {
            if (selected) {
              setState(() => _selectedSensor = sensor);
            }
          },
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE5E9FF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFE7F2EB),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.analytics_outlined,
              size: 38,
              color: dashboardGreen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Trends',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF182235),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Grafik tren akan tersedia saat riwayat sensor tersedia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF5C667A),
              fontFamily: 'serif',
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FE),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: const Color(0xFFE5E9FF)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 17,
                  color: Color(0xFF53617A),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Firebase Realtime Database pada path "monitoring" menyimpan nilai sensor terkini. Titik data grafik akan terakumulasi secara realtime seiring ESP32 mengirimkan pembacaan baru saat aplikasi berjalan.',
                    style: TextStyle(
                      color: Color(0xFF53617A),
                      fontFamily: 'serif',
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(
    List<SensorReading> readings,
    SensorStatistics stats,
  ) {
    final validPointsCount = readings
        .where((r) => r.getValue(_selectedSensor) != null)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SensorTrendChart(
          readings: readings,
          type: _selectedSensor,
          height: 220,
        ),
        if (validPointsCount == 1) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF9E6),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: const Color(0xFFFFE08A)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Color(0xFF9A5700),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Baru 1 titik data diterima. Menunggu pembaruan berikutnya dari ESP32 untuk membentuk garis tren.',
                    style: TextStyle(
                      color: Color(0xFF9A5700),
                      fontFamily: 'serif',
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatisticsCards(SensorStatistics stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildStatCard(
                  width: cardWidth,
                  title: 'Nilai Terbaru',
                  value: _formatCurrentValue(),
                  subtitle: _formatCurrentStatus(),
                  color: _selectedSensor.color,
                ),
                _buildStatCard(
                  width: cardWidth,
                  title: 'Rata-rata Sesi',
                  value: stats.formatAverage(),
                  subtitle: _selectedSensor.unit.isNotEmpty
                      ? 'Satuan: ${_selectedSensor.unit}'
                      : 'Nilai digital',
                  color: const Color(0xFF182235),
                ),
                _buildStatCard(
                  width: cardWidth,
                  title: 'Minimum Sesi',
                  value: stats.formatMin(),
                  subtitle: _selectedSensor.unit.isNotEmpty
                      ? 'Satuan: ${_selectedSensor.unit}'
                      : 'Nilai terendah',
                  color: const Color(0xFF2B8A3E),
                ),
                _buildStatCard(
                  width: cardWidth,
                  title: 'Maksimum Sesi',
                  value: stats.formatMax(),
                  subtitle: _selectedSensor.unit.isNotEmpty
                      ? 'Satuan: ${_selectedSensor.unit}'
                      : 'Nilai tertinggi',
                  color: const Color(0xFFD9480F),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: const Color(0xFFE5E9FF)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 16,
                    color: Color(0xFF53617A),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rentang waktu grafik: ${stats.formatTimeRange()}',
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 12,
                        color: Color(0xFF182235),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F3FF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      '${stats.count} Titik Sampel',
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 11,
                        color: Color(0xFF53617A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required double width,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE5E9FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF53617A),
              fontFamily: 'serif',
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'serif',
              fontSize: 11,
              color: Color(0xFF7A879E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirebaseLimitationInfo() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE5E9FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.storage_outlined,
                size: 16,
                color: Color(0xFF53617A),
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Informasi Sumber Data & Riwayat Firebase',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF182235),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '• Path Firebase yang digunakan: "monitoring" (sama dengan Dashboard).\n'
            '• ESP32 memperbarui nilai sensor terkini secara berkala ke node ini.\n'
            '• Karena node Firebase saat ini tidak menyimpan riwayat log masa lalu, grafik tren dibentuk secara dinamis berdasarkan sampel data realtime selama sesi aplikasi aktif.',
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 12,
              color: Color(0xFF53617A),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrentValue() {
    final raw = _currentSensor?[_selectedSensor.id];
    if (raw == null) return '—';
    if (_selectedSensor == SensorType.ldr) {
      final intVal = int.tryParse(raw.toString());
      return intVal == 0 ? 'Terang' : 'Gelap';
    }
    if (_selectedSensor == SensorType.ir) {
      final intVal = int.tryParse(raw.toString());
      return intVal == 0 ? 'Terdeteksi' : 'Bebas';
    }
    if (_selectedSensor == SensorType.soilMoisture) {
      return '$raw ${_selectedSensor.unit}'.trim();
    }
    return '$raw ${_selectedSensor.unit}'.trim();
  }

  String _formatCurrentStatus() {
    final raw = _currentSensor?[_selectedSensor.id];
    if (raw == null) return 'Menunggu data';
    if (_selectedSensor.minNormal != null && _selectedSensor.maxNormal != null) {
      final numVal = double.tryParse(raw.toString());
      if (numVal != null) {
        final isNormal = numVal >= _selectedSensor.minNormal! &&
            numVal <= _selectedSensor.maxNormal!;
        return isNormal ? 'Normal' : 'Perlu perhatian';
      }
    }
    return _selectedSensor.hardware;
  }

  static String _formatClock(DateTime time) {
    final local = time.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:'
        '${local.second.toString().padLeft(2, '0')}';
  }
}

import 'package:flutter/material.dart';

import '../theme/dashboard_theme.dart';

const Color _ink = Color(0xFF182235);
const Color _mutedInk = Color(0xFF53617A);
const Color _line = Color(0xFFE5E9FF);
const Color _amber = Color(0xFF9A5700);

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    required this.connected,
    required this.hasError,
    required this.lastUpdate,
    required this.onProfileTap,
    super.key,
  });

  final bool connected;
  final bool hasError;
  final DateTime? lastUpdate;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = connected ? dashboardGreen : _amber;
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
            Text(
              hasError
                  ? 'NODE-04 • CONNECTION ERROR'
                  : connected
                  ? 'NODE-04 • CONNECTED'
                  : 'NODE-04 • CONNECTING',
              style: TextStyle(
                color: statusColor,
                fontFamily: 'serif',
                fontSize: 13,
                letterSpacing: 0.3,
              ),
            ),
            const Spacer(),
            Material(
              color: dashboardGreen,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Profil perangkat',
                onPressed: onProfileTap,
                icon: const Icon(Icons.person_outline, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Dragon Fruit Monitoring Dashboard',
          style: TextStyle(
            color: _ink,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(Icons.sync, size: 15, color: _mutedInk),
            const SizedBox(width: 5),
            Text(
              'SYNC: ${_formatTimestamp(lastUpdate)}',
              style: const TextStyle(
                color: _mutedInk,
                fontFamily: 'serif',
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _formatTimestamp(DateTime? time) {
    if (time == null) return 'menunggu data';
    final localTime = time.toLocal();
    final offset = localTime.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '${localTime.year}-${_twoDigits(localTime.month)}-'
        '${_twoDigits(localTime.day)} ${_twoDigits(localTime.hour)}:'
        '${_twoDigits(localTime.minute)}:${_twoDigits(localTime.second)} '
        'UTC$sign$hours:$minutes';
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class SystemStatusCard extends StatelessWidget {
  const SystemStatusCard({
    required this.sensor,
    required this.lastUpdate,
    required this.hasError,
    super.key,
  });

  final Map<String, dynamic>? sensor;
  final DateTime? lastUpdate;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final environment = _environmentStatus();
    final environmentColor = environment == 'Optimal' ? dashboardGreen : _amber;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F2EB),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    '●  Kondisi Lingkungan: $environment',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: environmentColor,
                      fontFamily: 'serif',
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                hasError
                    ? 'STREAM ERROR'
                    : lastUpdate == null
                    ? 'STREAM: WAIT'
                    : 'STREAM: AKTIF',
                style: const TextStyle(
                  color: _mutedInk,
                  fontFamily: 'serif',
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: _line),
          ),
          Row(
            children: [
              const Icon(Icons.access_time, size: 15, color: _mutedInk),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  lastUpdate == null
                      ? 'Update: menunggu data'
                      : 'Update: ${_clockTime(lastUpdate!)}',
                  style: const TextStyle(
                    color: Color(0xFF526052),
                    fontFamily: 'serif',
                    fontSize: 12,
                  ),
                ),
              ),
              const Text(
                'Firebase • Wi-Fi',
                style: TextStyle(
                  color: _mutedInk,
                  fontFamily: 'serif',
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _environmentStatus() {
    final temperatureValue = sensor?['suhu'];
    final humidityValue = sensor?['kelembapanUdara'];
    if (temperatureValue == null || humidityValue == null) {
      return lastUpdate == null ? 'Menunggu data' : 'Data terbatas';
    }
    final temperature = _number(temperatureValue);
    final humidity = _number(humidityValue);
    if (temperature == null || humidity == null) return 'Data tidak valid';
    final isOptimal =
        temperature >= 24 &&
        temperature <= 28 &&
        humidity >= 60 &&
        humidity <= 75;
    return isOptimal ? 'Optimal' : 'Perlu perhatian';
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static String _clockTime(DateTime time) {
    final localTime = time.toLocal();
    return '${localTime.hour.toString().padLeft(2, '0')}:'
        '${localTime.minute.toString().padLeft(2, '0')}:'
        '${localTime.second.toString().padLeft(2, '0')}';
  }
}

class SensorMetricCard extends StatelessWidget {
  const SensorMetricCard({
    required this.width,
    required this.title,
    required this.identifier,
    required this.value,
    required this.status,
    required this.statusColor,
    this.unit = '',
    this.compactValue = false,
    super.key,
  });

  final double width;
  final String title;
  final String identifier;
  final String value;
  final String unit;
  final String status;
  final Color statusColor;
  final bool compactValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 190,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _mutedInk,
                    fontFamily: 'serif',
                    fontSize: 14,
                    letterSpacing: 0.25,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            identifier,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _mutedInk,
              fontFamily: 'serif',
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontFamily: 'serif',
                    fontSize: compactValue ? 25 : 31,
                    letterSpacing: -0.7,
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(
                  unit,
                  style: const TextStyle(
                    color: _mutedInk,
                    fontFamily: 'serif',
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: statusColor,
              fontFamily: 'serif',
              fontSize: 12,
            ),
          ),
          const Spacer(),
          const Divider(height: 1, color: _line),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class IrSection extends StatelessWidget {
  const IrSection({required this.irValue, super.key});

  final Object? irValue;

  @override
  Widget build(BuildContext context) {
    final hasValue = irValue != null;
    final detected = irValue == 0;
    final indicatorColor = !hasValue
        ? _mutedInk
        : detected
        ? dashboardGreen
        : _amber;
    final status = !hasValue
        ? 'Menunggu data sensor'
        : detected
        ? 'Objek terdeteksi'
        : 'Tidak ada objek';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sensors_outlined,
                color: dashboardGreen,
                size: 22,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Objek Terdeteksi Sensor IR',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EDFF),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'SENSOR IR',
                  style: TextStyle(
                    color: _mutedInk,
                    fontFamily: 'serif',
                    fontSize: 11,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2FF),
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: indicatorColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: TextStyle(
                          color: indicatorColor,
                          fontFamily: 'serif',
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Text(
                      'INPUT DIGITAL',
                      style: TextStyle(
                        color: _mutedInk,
                        fontFamily: 'serif',
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: _line),
                ),
                Text(
                  hasValue ? (detected ? 'DETECTED' : 'CLEAR') : '—',
                  style: const TextStyle(
                    color: _ink,
                    fontFamily: 'serif',
                    fontSize: 29,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Status saat ini • Sensor IR',
                  style: TextStyle(
                    color: Color(0xFF526052),
                    fontFamily: 'serif',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.history, size: 17, color: _mutedInk),
              SizedBox(width: 7),
              Text(
                'Riwayat event',
                style: TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Belum ada riwayat event Firebase.',
            style: TextStyle(
              color: _mutedInk,
              fontFamily: 'serif',
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

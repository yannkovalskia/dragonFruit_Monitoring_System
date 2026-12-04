import 'package:flutter/material.dart';

import '../theme/dashboard_theme.dart';

enum SensorType {
  suhu(
    id: 'suhu',
    label: 'Suhu Udara',
    shortName: 'Suhu',
    unit: '°C',
    hardware: 'DHT22 • SUHU',
    icon: Icons.thermostat_outlined,
    color: Color(0xFFD9480F),
    isDigital: false,
    minNormal: 24,
    maxNormal: 28,
  ),
  kelembapanUdara(
    id: 'kelembapanUdara',
    label: 'Kelembapan Udara',
    shortName: 'Kelembapan',
    unit: '%',
    hardware: 'DHT22 • KELEMBAPAN',
    icon: Icons.water_drop_outlined,
    color: Color(0xFF1971C2),
    isDigital: false,
    minNormal: 60,
    maxNormal: 75,
  ),
  soilMoisture(
    id: 'soilMoisture',
    label: 'Kelembapan Tanah',
    shortName: 'Tanah',
    unit: 'ADC',
    hardware: 'SOIL MOISTURE',
    icon: Icons.grass_outlined,
    color: Color(0xFF2B8A3E),
    isDigital: false,
  ),
  ldr(
    id: 'ldr',
    label: 'Intensitas Cahaya',
    shortName: 'Cahaya (LDR)',
    unit: '',
    hardware: 'LDR DIGITAL',
    icon: Icons.wb_sunny_outlined,
    color: Color(0xFFE67700),
    isDigital: true,
  ),
  ir(
    id: 'ir',
    label: 'Sensor Infrared',
    shortName: 'Sensor IR',
    unit: '',
    hardware: 'SENSOR IR',
    icon: Icons.sensors_outlined,
    color: Color(0xFF7048E8),
    isDigital: true,
  );

  const SensorType({
    required this.id,
    required this.label,
    required this.shortName,
    required this.unit,
    required this.hardware,
    required this.icon,
    required this.color,
    required this.isDigital,
    this.minNormal,
    this.maxNormal,
  });

  final String id;
  final String label;
  final String shortName;
  final String unit;
  final String hardware;
  final IconData icon;
  final Color color;
  final bool isDigital;
  final double? minNormal;
  final double? maxNormal;
}

class SensorReading {
  const SensorReading({
    required this.timestamp,
    this.suhu,
    this.kelembapanUdara,
    this.soilMoisture,
    this.ldr,
    this.ir,
  });

  final DateTime timestamp;
  final double? suhu;
  final double? kelembapanUdara;
  final double? soilMoisture;
  final int? ldr;
  final int? ir;

  factory SensorReading.fromMap(
    Map<String, dynamic> map, {
    DateTime? timestamp,
  }) {
    return SensorReading(
      timestamp: timestamp ?? DateTime.now(),
      suhu: _parseNum(map['suhu']),
      kelembapanUdara: _parseNum(map['kelembapanUdara']),
      soilMoisture: _parseNum(map['soilMoisture']),
      ldr: _parseInt(map['ldr']),
      ir: _parseInt(map['ir']),
    );
  }

  bool hasSameValues(SensorReading other) {
    return suhu == other.suhu &&
        kelembapanUdara == other.kelembapanUdara &&
        soilMoisture == other.soilMoisture &&
        ldr == other.ldr &&
        ir == other.ir;
  }

  static double? _parseNum(Object? val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString());
  }

  static int? _parseInt(Object? val) {
    if (val == null) return null;
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val.toString());
  }

  double? getValue(SensorType type) {
    switch (type) {
      case SensorType.suhu:
        return suhu;
      case SensorType.kelembapanUdara:
        return kelembapanUdara;
      case SensorType.soilMoisture:
        return soilMoisture;
      case SensorType.ldr:
        return ldr?.toDouble();
      case SensorType.ir:
        return ir?.toDouble();
    }
  }

  String formatDisplayValue(SensorType type) {
    final val = getValue(type);
    if (val == null) return '—';
    if (type == SensorType.ldr) {
      return val.toInt() == 0 ? 'Terang' : 'Gelap';
    }
    if (type == SensorType.ir) {
      return val.toInt() == 0 ? 'Terdeteksi' : 'Bebas';
    }
    if (type == SensorType.soilMoisture) {
      return '${val.toInt()} ${type.unit}'.trim();
    }
    return '${val.toStringAsFixed(1)} ${type.unit}'.trim();
  }

  String formatStatus(SensorType type) {
    final val = getValue(type);
    if (val == null) return 'Menunggu data';
    if (type == SensorType.ldr) {
      return val.toInt() == 0 ? 'Cahaya terdeteksi' : 'Kondisi gelap';
    }
    if (type == SensorType.ir) {
      return val.toInt() == 0 ? 'Objek terdeteksi' : 'Tidak ada objek';
    }
    if (type.minNormal != null && type.maxNormal != null) {
      final isNormal = val >= type.minNormal! && val <= type.maxNormal!;
      return isNormal ? 'Normal' : 'Perlu perhatian';
    }
    return 'Nilai aktif';
  }

  Color statusColor(SensorType type) {
    final val = getValue(type);
    if (val == null) return const Color(0xFF53617A);
    if (type == SensorType.ldr) {
      return val.toInt() == 0 ? dashboardGreen : const Color(0xFF9A5700);
    }
    if (type == SensorType.ir) {
      return val.toInt() == 0 ? dashboardGreen : const Color(0xFF9A5700);
    }
    if (type.minNormal != null && type.maxNormal != null) {
      final isNormal = val >= type.minNormal! && val <= type.maxNormal!;
      return isNormal ? dashboardGreen : const Color(0xFF9A5700);
    }
    return dashboardGreen;
  }
}

class SensorStatistics {
  const SensorStatistics({
    required this.type,
    required this.count,
    this.latest,
    this.min,
    this.max,
    this.average,
    this.startTime,
    this.endTime,
  });

  final SensorType type;
  final int count;
  final double? latest;
  final double? min;
  final double? max;
  final double? average;
  final DateTime? startTime;
  final DateTime? endTime;

  factory SensorStatistics.fromReadings(
    List<SensorReading> readings,
    SensorType type,
  ) {
    final validPoints = <({DateTime time, double value})>[];
    for (final reading in readings) {
      final val = reading.getValue(type);
      if (val != null) {
        validPoints.add((time: reading.timestamp, value: val));
      }
    }

    if (validPoints.isEmpty) {
      return SensorStatistics(type: type, count: 0);
    }

    double minVal = validPoints.first.value;
    double maxVal = validPoints.first.value;
    double sum = 0;

    for (final p in validPoints) {
      if (p.value < minVal) minVal = p.value;
      if (p.value > maxVal) maxVal = p.value;
      sum += p.value;
    }

    return SensorStatistics(
      type: type,
      count: validPoints.length,
      latest: validPoints.last.value,
      min: minVal,
      max: maxVal,
      average: sum / validPoints.length,
      startTime: validPoints.first.time,
      endTime: validPoints.last.time,
    );
  }

  String formatMin() {
    if (min == null) return '—';
    if (type.isDigital || type == SensorType.soilMoisture) {
      return min!.toInt().toString();
    }
    return min!.toStringAsFixed(1);
  }

  String formatMax() {
    if (max == null) return '—';
    if (type.isDigital || type == SensorType.soilMoisture) {
      return max!.toInt().toString();
    }
    return max!.toStringAsFixed(1);
  }

  String formatAverage() {
    if (average == null) return '—';
    if (type.isDigital) {
      return average!.toStringAsFixed(2);
    }
    if (type == SensorType.soilMoisture) {
      return average!.toStringAsFixed(0);
    }
    return average!.toStringAsFixed(1);
  }

  String formatTimeRange() {
    if (startTime == null || endTime == null) return '—';
    return '${_formatClock(startTime!)} – ${_formatClock(endTime!)}';
  }

  static String _formatClock(DateTime time) {
    final local = time.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:'
        '${local.second.toString().padLeft(2, '0')}';
  }
}


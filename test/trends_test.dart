import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dragonfruit_monitoring/models/sensor_reading.dart';
import 'package:dragonfruit_monitoring/screens/trends_page.dart';
import 'package:dragonfruit_monitoring/widgets/sensor_trend_chart.dart';

void main() {
  group('SensorReading and SensorStatistics unit tests', () {
    test('SensorReading correctly parses Firebase map data', () {
      final now = DateTime(2026, 11, 7, 8, 30, 0);
      final reading = SensorReading.fromMap({
        'suhu': 27.5,
        'kelembapanUdara': 68,
        'soilMoisture': 1850,
        'ldr': 0,
        'ir': 1,
      }, timestamp: now);

      expect(reading.suhu, 27.5);
      expect(reading.kelembapanUdara, 68.0);
      expect(reading.soilMoisture, 1850.0);
      expect(reading.ldr, 0);
      expect(reading.ir, 1);
      expect(reading.timestamp, now);

      final sameReading = SensorReading.fromMap({
        'suhu': 27.5,
        'kelembapanUdara': 68,
        'soilMoisture': 1850,
        'ldr': 0,
        'ir': 1,
      }, timestamp: DateTime(2026, 11, 7, 8, 30, 1));

      final differentReading = SensorReading.fromMap({
        'suhu': 28.0,
        'kelembapanUdara': 68,
        'soilMoisture': 1850,
        'ldr': 0,
        'ir': 1,
      }, timestamp: now);

      expect(reading.hasSameValues(sameReading), isTrue);
      expect(reading.hasSameValues(differentReading), isFalse);

      expect(reading.formatDisplayValue(SensorType.suhu), '27.5 °C');
      expect(reading.formatDisplayValue(SensorType.ldr), 'Terang');
      expect(reading.formatDisplayValue(SensorType.ir), 'Bebas');
      expect(reading.formatStatus(SensorType.suhu), 'Normal');
    });

    test('SensorStatistics calculates min, max, average, and time range', () {
      final t1 = DateTime(2026, 11, 7, 8, 0, 0);
      final t2 = DateTime(2026, 11, 7, 8, 5, 0);
      final t3 = DateTime(2026, 11, 7, 8, 10, 0);

      final readings = [
        SensorReading(timestamp: t1, suhu: 25.0),
        SensorReading(timestamp: t2, suhu: 28.0),
        SensorReading(timestamp: t3, suhu: 27.0),
      ];

      final stats =
          SensorStatistics.fromReadings(readings, SensorType.suhu);

      expect(stats.count, 3);
      expect(stats.min, 25.0);
      expect(stats.max, 28.0);
      expect(stats.average, closeTo(26.66, 0.01));
      expect(stats.latest, 27.0);
      expect(stats.formatMin(), '25.0');
      expect(stats.formatMax(), '28.0');
      expect(stats.formatAverage(), '26.7');
    });
  });

  group('TrendsPage widget tests', () {
    testWidgets('renders empty state when no readings are provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TrendsPage(readings: []),
          ),
        ),
      );

      expect(find.text('Trends'), findsOneWidget);
      expect(
        find.text('Grafik tren akan tersedia saat riwayat sensor tersedia.'),
        findsOneWidget,
      );
      expect(find.text('Informasi Sumber Data & Riwayat Firebase'), findsNothing);
    });

    testWidgets(
        'renders chart, stats, and sensor chips when multiple readings are provided',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final t1 = DateTime(2026, 11, 7, 8, 0, 0);
      final t2 = DateTime(2026, 11, 7, 8, 5, 0);

      final readings = [
        SensorReading(
          timestamp: t1,
          suhu: 26.0,
          kelembapanUdara: 65.0,
          soilMoisture: 1800,
          ldr: 0,
          ir: 1,
        ),
        SensorReading(
          timestamp: t2,
          suhu: 27.2,
          kelembapanUdara: 68.0,
          soilMoisture: 1820,
          ldr: 0,
          ir: 0,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TrendsPage(
              readings: readings,
              latestSensor: const {
                'suhu': 27.2,
                'kelembapanUdara': 68.0,
                'soilMoisture': 1820,
                'ldr': 0,
                'ir': 0,
              },
              lastUpdate: t2,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      // Verify header and chips
      expect(find.text('Tren Riwayat Sensor'), findsOneWidget);
      expect(find.text('Tren Suhu Udara'), findsOneWidget);
      expect(find.byType(SensorTrendChart), findsOneWidget);

      // Verify stats cards
      expect(find.text('Nilai Terbaru'), findsOneWidget);
      expect(find.text('Rata-rata Sesi'), findsOneWidget);
      expect(find.text('Minimum Sesi'), findsOneWidget);
      expect(find.text('Maksimum Sesi'), findsOneWidget);
      expect(find.text('2 Titik Sampel'), findsOneWidget);

      // Switch sensor to Kelembapan
      await tester.tap(find.text('Kelembapan'));
      await tester.pumpAndSettle();

      expect(find.text('Tren Kelembapan Udara'), findsOneWidget);

      // Switch sensor to Tanah
      await tester.tap(find.text('Tanah'));
      await tester.pumpAndSettle();

      expect(find.text('Tren Kelembapan Tanah'), findsOneWidget);

      // Switch sensor to LDR
      await tester.tap(find.text('Cahaya (LDR)'));
      await tester.pumpAndSettle();

      expect(find.text('Tren Intensitas Cahaya'), findsOneWidget);

      // Switch sensor to IR
      await tester.tap(find.text('Sensor IR'));
      await tester.pumpAndSettle();

      expect(find.text('Tren Sensor Infrared'), findsOneWidget);

      // Verify Firebase transparency section
      expect(
        find.text('Informasi Sumber Data & Riwayat Firebase'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

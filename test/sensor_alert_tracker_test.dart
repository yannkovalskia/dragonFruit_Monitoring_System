import 'package:flutter_test/flutter_test.dart';

import 'package:dragonfruit_monitoring/models/sensor_alert.dart';
import 'package:dragonfruit_monitoring/models/sensor_reading.dart';

void main() {
  SensorReading reading({double? temperature, double? humidity, double? soil}) {
    return SensorReading(
      timestamp: DateTime(2026, 11, 8),
      suhu: temperature,
      kelembapanUdara: humidity,
      soilMoisture: soil,
    );
  }

  group('SensorAlertTracker', () {
    test('activates a high temperature alert above the threshold', () {
      final tracker = SensorAlertTracker();
      final update = tracker.update(reading(temperature: 37));

      expect(update.newlyActiveAlerts, hasLength(1));
      expect(update.activeAlerts.single.kind, SensorAlertKind.highTemperature);
      expect(
        update.notificationBody,
        'Suhu tinggi: 37°C. Periksa kondisi tanaman.',
      );
    });

    test('activates low and high air humidity alerts', () {
      final lowHumidityTracker = SensorAlertTracker();
      expect(
        lowHumidityTracker
            .update(reading(humidity: 35))
            .activeAlerts
            .single
            .kind,
        SensorAlertKind.lowAirHumidity,
      );

      final highHumidityTracker = SensorAlertTracker();
      expect(
        highHumidityTracker
            .update(reading(humidity: 90))
            .activeAlerts
            .single
            .kind,
        SensorAlertKind.highAirHumidity,
      );
    });

    test('activates dry soil at the dry ADC threshold', () {
      final tracker = SensorAlertTracker();
      final update = tracker.update(reading(soil: 2800));

      expect(update.newlyActiveAlerts.single.kind, SensorAlertKind.drySoil);
      expect(
        update.notificationBody,
        contains('Soil moisture kering: ADC 2800'),
      );
    });

    test('combines simultaneous abnormal sensors in one notification body', () {
      final tracker = SensorAlertTracker();
      final update = tracker.update(
        reading(temperature: 37, humidity: 35, soil: 2800),
      );

      expect(update.newlyActiveAlerts, hasLength(3));
      expect(
        update.notificationBody,
        'Suhu tinggi: 37°C. Kelembapan udara rendah: 35%. '
        'Soil moisture kering: ADC 2800. Periksa kondisi tanaman.',
      );
    });

    test('does not reactivate an unchanged abnormal condition', () {
      final tracker = SensorAlertTracker();
      tracker.update(reading(temperature: 37));

      final update = tracker.update(reading(temperature: 37));

      expect(update.newlyActiveAlerts, isEmpty);
      expect(update.activeAlerts, hasLength(1));
    });

    test('clears alerts when readings return to normal', () {
      final tracker = SensorAlertTracker();
      tracker.update(reading(temperature: 37, humidity: 35));

      final update = tracker.update(reading(temperature: 35, humidity: 40));

      expect(update.newlyActiveAlerts, isEmpty);
      expect(update.activeAlerts, isEmpty);
    });

    test('notifies again after the same condition returns from normal', () {
      final tracker = SensorAlertTracker();
      final firstAlert = tracker.update(reading(temperature: 37));
      tracker.update(reading(temperature: 35));
      final secondAlert = tracker.update(reading(temperature: 38));

      expect(firstAlert.newlyActiveAlerts, hasLength(1));
      expect(secondAlert.newlyActiveAlerts, hasLength(1));
      expect(
        secondAlert.newlyActiveAlerts.single.kind,
        SensorAlertKind.highTemperature,
      );
    });

    test('uses hysteresis to clear dry soil only at normal ADC threshold', () {
      final tracker = SensorAlertTracker();
      tracker.update(reading(soil: 2800));

      expect(tracker.update(reading(soil: 2500)).activeAlerts, hasLength(1));
      final cleared = tracker.update(reading(soil: 2000));

      expect(cleared.activeAlerts, isEmpty);
    });
  });
}

import 'sensor_reading.dart';

/// Temporary test thresholds; validate them against agronomic requirements
/// before using them as production limits.
class SensorAlertThresholds {
  const SensorAlertThresholds._();

  static const double highTemperatureCelsius = 35;
  static const double lowAirHumidityPercent = 40;
  static const double highAirHumidityPercent = 85;
  static const double drySoilAdc = 2800;
  static const double normalSoilAdc = 2000;
}

enum SensorAlertKind {
  highTemperature,
  lowAirHumidity,
  highAirHumidity,
  drySoil,
}

class ActiveSensorAlert {
  const ActiveSensorAlert({required this.kind, required this.message});

  final SensorAlertKind kind;
  final String message;
}

class SensorAlertUpdate {
  const SensorAlertUpdate({
    required this.newlyActiveAlerts,
    required this.activeAlerts,
  });

  final List<ActiveSensorAlert> newlyActiveAlerts;
  final List<ActiveSensorAlert> activeAlerts;

  String get notificationBody =>
      '${activeAlerts.map((alert) => alert.message).join('. ')}.'
      ' Periksa kondisi tanaman.';
}

class SensorAlertTracker {
  bool _highTemperature = false;
  bool _lowAirHumidity = false;
  bool _highAirHumidity = false;
  bool _drySoil = false;
  double? _latestTemperature;
  double? _latestHumidity;
  double? _latestSoilMoisture;

  List<ActiveSensorAlert> get activeAlerts => _buildActiveAlerts();

  SensorAlertUpdate update(SensorReading reading) {
    final previousKinds = activeAlerts.map((alert) => alert.kind).toSet();

    final temperature = reading.suhu;
    if (temperature != null) {
      _latestTemperature = temperature;
      _highTemperature =
          temperature > SensorAlertThresholds.highTemperatureCelsius;
    }

    final humidity = reading.kelembapanUdara;
    if (humidity != null) {
      _latestHumidity = humidity;
      _lowAirHumidity =
          humidity < SensorAlertThresholds.lowAirHumidityPercent;
      _highAirHumidity =
          humidity > SensorAlertThresholds.highAirHumidityPercent;
    }

    final soilMoisture = reading.soilMoisture;
    if (soilMoisture != null) {
      _latestSoilMoisture = soilMoisture;
      if (_drySoil) {
        if (soilMoisture <= SensorAlertThresholds.normalSoilAdc) {
          _drySoil = false;
        }
      } else if (soilMoisture >= SensorAlertThresholds.drySoilAdc) {
        _drySoil = true;
      }
    }

    final currentAlerts = _buildActiveAlerts();
    return SensorAlertUpdate(
      newlyActiveAlerts: currentAlerts
          .where((alert) => !previousKinds.contains(alert.kind))
          .toList(growable: false),
      activeAlerts: currentAlerts,
    );
  }

  List<ActiveSensorAlert> _buildActiveAlerts() {
    return [
      if (_highTemperature && _latestTemperature != null)
        ActiveSensorAlert(
          kind: SensorAlertKind.highTemperature,
          message: 'Suhu tinggi: ${_formatValue(_latestTemperature!)}°C',
        ),
      if (_lowAirHumidity && _latestHumidity != null)
        ActiveSensorAlert(
          kind: SensorAlertKind.lowAirHumidity,
          message:
              'Kelembapan udara rendah: '
              '${_formatValue(_latestHumidity!)}%',
        ),
      if (_highAirHumidity && _latestHumidity != null)
        ActiveSensorAlert(
          kind: SensorAlertKind.highAirHumidity,
          message:
              'Kelembapan udara tinggi: '
              '${_formatValue(_latestHumidity!)}%',
        ),
      if (_drySoil && _latestSoilMoisture != null)
        ActiveSensorAlert(
          kind: SensorAlertKind.drySoil,
          message:
              'Soil moisture kering: ADC '
              '${_formatValue(_latestSoilMoisture!)}',
        ),
    ];
  }

  static String _formatValue(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }
}

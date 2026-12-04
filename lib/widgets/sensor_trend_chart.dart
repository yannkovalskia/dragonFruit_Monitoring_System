import 'package:flutter/material.dart';

import '../models/sensor_reading.dart';

class SensorTrendChart extends StatefulWidget {
  const SensorTrendChart({
    required this.readings,
    required this.type,
    this.height = 240,
    super.key,
  });

  final List<SensorReading> readings;
  final SensorType type;
  final double height;

  @override
  State<SensorTrendChart> createState() => _SensorTrendChartState();
}

class _SensorTrendChartState extends State<SensorTrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant SensorTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final validPoints = <({DateTime time, double value})>[];
    for (final reading in widget.readings) {
      final val = reading.getValue(widget.type);
      if (val != null) {
        validPoints.add((time: reading.timestamp, value: val));
      }
    }

    if (validPoints.length < 2) {
      return Container(
        height: widget.height,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0xFFE5E9FF)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.type.icon,
              size: 36,
              color: widget.type.color.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            Text(
              validPoints.isEmpty
                  ? 'Belum ada data untuk ${widget.type.label}'
                  : 'Satu titik pembacaan tercatat (${validPoints.first.value.toStringAsFixed(1)} ${widget.type.unit})',
              style: const TextStyle(
                fontFamily: 'serif',
                color: Color(0xFF53617A),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Grafik tren memerlukan minimal 2 titik data pembaruan.',
              style: TextStyle(
                fontFamily: 'serif',
                color: Color(0xFF8896AB),
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final selectedIndex = _selectedIndex != null &&
            _selectedIndex! < validPoints.length
        ? _selectedIndex
        : null;

    final selectedPoint =
        selectedIndex != null ? validPoints[selectedIndex] : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE5E9FF)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: widget.type.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tren ${widget.type.label}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Color(0xFF182235),
                  ),
                ),
              ),
              if (widget.type.unit.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F3FF),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    'Satuan: ${widget.type.unit}',
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 11,
                      color: Color(0xFF53617A),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (selectedPoint != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: widget.type.color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: widget.type.color.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: 14,
                    color: widget.type.color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Waktu: ${_formatTime(selectedPoint.time)}',
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 11,
                      color: Color(0xFF182235),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Nilai: ${_formatValue(selectedPoint.value, widget.type)}',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: widget.type.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: widget.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onPanDown: (details) =>
                      _handleTouch(details.localPosition, constraints.maxWidth,
                          validPoints.length),
                  onPanUpdate: (details) =>
                      _handleTouch(details.localPosition, constraints.maxWidth,
                          validPoints.length),
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, widget.height),
                    painter: _ChartPainter(
                      points: validPoints,
                      type: widget.type,
                      selectedIndex: selectedIndex,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Awal: ${_formatTime(validPoints.first.time)}',
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 11,
                  color: Color(0xFF7A879E),
                ),
              ),
              Text(
                'Akhir: ${_formatTime(validPoints.last.time)}',
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 11,
                  color: Color(0xFF7A879E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Center(
            child: Text(
              'Sentuh titik untuk melihat detail nilai',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 10,
                fontStyle: FontStyle.italic,
                color: Color(0xFF9AA5B8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleTouch(Offset localPosition, double totalWidth, int count) {
    const leftPadding = 42.0;
    const rightPadding = 16.0;
    final chartWidth = totalWidth - leftPadding - rightPadding;
    if (chartWidth <= 0 || count < 2) return;

    final x = (localPosition.dx - leftPadding).clamp(0.0, chartWidth);
    final progress = x / chartWidth;
    final index = (progress * (count - 1)).round().clamp(0, count - 1);

    setState(() {
      _selectedIndex = index;
    });
  }

  static String _formatTime(DateTime time) {
    final local = time.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:'
        '${local.second.toString().padLeft(2, '0')}';
  }

  static String _formatValue(double value, SensorType type) {
    if (type == SensorType.ldr) {
      return value.toInt() == 0 ? 'Terang (0)' : 'Gelap (1)';
    }
    if (type == SensorType.ir) {
      return value.toInt() == 0 ? 'Terdeteksi (0)' : 'Bebas (1)';
    }
    if (type == SensorType.soilMoisture) {
      return '${value.toInt()} ${type.unit}'.trim();
    }
    return '${value.toStringAsFixed(1)} ${type.unit}'.trim();
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.points,
    required this.type,
    required this.selectedIndex,
  });

  final List<({DateTime time, double value})> points;
  final SensorType type;
  final int? selectedIndex;

  static const double leftPadding = 42.0;
  static const double rightPadding = 16.0;
  static const double topPadding = 14.0;
  static const double bottomPadding = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - leftPadding - rightPadding;
    final chartHeight = size.height - topPadding - bottomPadding;

    if (chartWidth <= 0 || chartHeight <= 0 || points.isEmpty) return;

    double minVal = points.first.value;
    double maxVal = points.first.value;
    for (final p in points) {
      if (p.value < minVal) minVal = p.value;
      if (p.value > maxVal) maxVal = p.value;
    }

    if (type.isDigital) {
      minVal = 0.0;
      maxVal = 1.0;
    } else {
      if (minVal == maxVal) {
        minVal -= 1.0;
        maxVal += 1.0;
      } else {
        final padding = (maxVal - minVal) * 0.12;
        minVal -= padding;
        maxVal += padding;
      }
    }

    final valueRange = (maxVal - minVal) > 0 ? (maxVal - minVal) : 1.0;

    _drawGridAndAxes(
      canvas,
      size,
      chartWidth,
      chartHeight,
      minVal,
      maxVal,
      valueRange,
    );

    _drawDataSeries(
      canvas,
      chartWidth,
      chartHeight,
      minVal,
      valueRange,
    );
  }

  void _drawGridAndAxes(
    Canvas canvas,
    Size size,
    double chartWidth,
    double chartHeight,
    double minVal,
    double maxVal,
    double valueRange,
  ) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E9FF)
      ..strokeWidth = 1;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    final divisions = type.isDigital ? 1 : 4;
    for (int i = 0; i <= divisions; i++) {
      final ratio = i / divisions;
      final y = topPadding + chartHeight * (1 - ratio);
      final value = minVal + valueRange * ratio;

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(leftPadding + chartWidth, y),
        gridPaint,
      );

      String labelText;
      if (type == SensorType.ldr) {
        labelText = i == 0 ? '0 (T)' : '1 (G)';
      } else if (type == SensorType.ir) {
        labelText = i == 0 ? '0 (D)' : '1 (B)';
      } else if (type == SensorType.soilMoisture) {
        labelText = value.round().toString();
      } else {
        labelText = value.toStringAsFixed(1);
      }

      textPainter.text = TextSpan(
        text: labelText,
        style: const TextStyle(
          color: Color(0xFF7A879E),
          fontSize: 10,
          fontFamily: 'serif',
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(leftPadding - textPainter.width - 6, y - textPainter.height / 2),
      );
    }
  }

  void _drawDataSeries(
    Canvas canvas,
    double chartWidth,
    double chartHeight,
    double minVal,
    double valueRange,
  ) {
    final offsets = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = leftPadding + (i / (points.length - 1)) * chartWidth;
      final normalizedY = (points[i].value - minVal) / valueRange;
      final y = topPadding + chartHeight * (1 - normalizedY.clamp(0.0, 1.0));
      offsets.add(Offset(x, y));
    }

    if (offsets.length < 2) return;

    final linePath = Path();
    linePath.moveTo(offsets.first.dx, offsets.first.dy);

    for (int i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      if (type.isDigital) {
        linePath.lineTo(p1.dx, p0.dy);
        linePath.lineTo(p1.dx, p1.dy);
      } else {
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }
    }

    final fillPath = Path.from(linePath);
    fillPath.lineTo(offsets.last.dx, topPadding + chartHeight);
    fillPath.lineTo(offsets.first.dx, topPadding + chartHeight);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          type.color.withValues(alpha: 0.22),
          type.color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(
        leftPadding,
        topPadding,
        chartWidth,
        chartHeight,
      ))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = type.color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, strokePaint);

    final dotFillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final dotBorderPaint = Paint()
      ..color = type.color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < offsets.length; i++) {
      final isSelected = selectedIndex == i;
      final radius = isSelected ? 5.5 : 3.5;

      if (isSelected) {
        final guidePaint = Paint()
          ..color = type.color.withValues(alpha: 0.4)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke;

        canvas.drawLine(
          Offset(offsets[i].dx, topPadding),
          Offset(offsets[i].dx, topPadding + chartHeight),
          guidePaint,
        );

        final glowPaint = Paint()
          ..color = type.color.withValues(alpha: 0.2)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(offsets[i], 9.0, glowPaint);
      }

      canvas.drawCircle(offsets[i], radius, dotFillPaint);
      canvas.drawCircle(offsets[i], radius, dotBorderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.type != type ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}

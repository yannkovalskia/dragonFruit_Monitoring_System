import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dragonfruit_monitoring/screens/monitoring_page.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      home: MonitoringPage(
        monitoringStream: const Stream<DatabaseEvent>.empty(),
      ),
    );
  }

  testWidgets('dashboard shows sensor cards and an honest IR history state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestApp());

    await tester.tap(find.byTooltip('Profil perangkat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Zona Riset Agrikultur A1'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Suhu Udara'), findsOneWidget);
    expect(find.text('Kelembapan Udara'), findsOneWidget);
    expect(find.text('Intensitas Cahaya'), findsOneWidget);
    expect(find.text('Kelembapan Tanah'), findsOneWidget);
    expect(find.text('Belum ada riwayat event Firebase.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unavailable sections have themed placeholders', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();

    expect(
      find.text('Grafik tren akan tersedia saat riwayat sensor tersedia.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan perangkat belum tersedia.'), findsOneWidget);

    await tester.tap(find.text('Deteksi IR'));
    await tester.pumpAndSettle();
    expect(find.text('Objek Terdeteksi Sensor IR'), findsOneWidget);
  });
}

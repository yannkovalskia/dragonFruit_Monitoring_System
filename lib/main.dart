import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'services/local_notification_service.dart';
import 'screens/monitoring_page.dart';
import 'theme/dashboard_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAuth.instance.signInAnonymously();

  try {
    await LocalNotificationService.instance.initialize();
  } on PlatformException catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local notifications',
      ),
    );
  } on MissingPluginException catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local notifications',
      ),
    );
  }

  runApp(const DragonFruitApp());
}

class DragonFruitApp extends StatelessWidget {
  const DragonFruitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Dragon Fruit Monitoring',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: dashboardBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: dashboardGreen,
          surface: dashboardBackground,
        ),
      ),
      home: const MonitoringPage(),
    );
  }
}

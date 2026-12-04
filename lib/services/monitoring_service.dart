import 'package:firebase_database/firebase_database.dart';

class MonitoringService {
  final DatabaseReference _ref =
      FirebaseDatabase.instance.ref('monitoring');

  Stream<DatabaseEvent> get monitoringStream {
    return _ref.onValue;
  }
}

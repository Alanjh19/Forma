import 'package:shared_preferences/shared_preferences.dart';

import '../catalog/exercise.dart';

class Store {
  Store(this.db);
  final SharedPreferences db;
  String get name => db.getString('name') ?? '';
  Future<bool> rename(String value) => db.setString('name', value);
  List<String> get sessions => db.getStringList('sessions') ?? [];
  Future<bool> save(Exercise e, int reps, bool manual) {
    final date = DateTime.now().toString().substring(0, 16);
    return db.setStringList('sessions', [
      '${e.title} · $reps rep.\n$date · ${manual ? "Manual" : "Cámara"}',
      ...sessions,
    ]);
  }
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../catalog/entry.dart';

class Store {
  Store(this.db);
  final SharedPreferences db;

  Map<String, dynamic> createBackup() => {
    'schemaVersion': 1,
    'createdAt': DateTime.now().toIso8601String(),
    'name': name,
    'workouts': sessions,
    'routines': routines,
    'favorites': favorites,
    'defaultRest': defaultRest,
    'recentRests': recentRests,
  };

  Future<void> restoreBackup(Object? value) async {
    if (value is! Map || value['schemaVersion'] != 1) {
      throw const FormatException(
        'El archivo no es un respaldo de Forma válido.',
      );
    }
    final workouts = value['workouts'];
    final routines = value['routines'];
    final favoriteIds = value['favorites'];
    final rest = value['defaultRest'];
    final recent = value['recentRests'];
    if (workouts is! List ||
        routines is! List ||
        favoriteIds is! List ||
        rest is! int ||
        recent is! List ||
        workouts.any((e) => e is! Map) ||
        routines.any((e) => e is! Map) ||
        favoriteIds.any((e) => e is! String) ||
        recent.any((e) => e is! int) ||
        rest < 0 ||
        rest > 600 ||
        recent.any((e) => e < 0 || e > 600)) {
      throw const FormatException('El respaldo está incompleto o dañado.');
    }
    await db.setString(
      'name',
      value['name'] is String ? value['name'] as String : '',
    );
    await db.setString('workouts', jsonEncode(workouts));
    await db.setString('routines', jsonEncode(routines));
    await db.setStringList('favorites', favoriteIds.cast<String>());
    await db.setInt('rest.default', rest);
    await db.setStringList('rest.recent', recent.map((e) => '$e').toList());
    await clearDraft();
  }

  int get defaultRest => (db.getInt("rest.default") ?? 90).clamp(0, 600);
  List<int> get recentRests => (db.getStringList("rest.recent") ?? [])
      .map(int.tryParse)
      .whereType<int>()
      .map((seconds) => seconds.clamp(0, 600))
      .toList();
  Future<void> rememberRest(int seconds, {bool makeDefault = false}) async {
    seconds = seconds.clamp(0, 600);
    if (makeDefault) await db.setInt("rest.default", seconds);
    if (seconds > 0) {
      await db.setStringList(
        "rest.recent",
        <int>{
          seconds,
          ...recentRests,
        }.take(4).map((n) => n.toString()).toList(),
      );
    }
  }

  String get name => db.getString('name') ?? '';
  Map<String, dynamic>? get draft {
    final value = db.getString('active_workout');
    return value == null ? null : jsonDecode(value) as Map<String, dynamic>;
  }

  Future<void> saveDraft(Map<String, dynamic> value) =>
      db.setString('active_workout', jsonEncode(value));
  Future<void> clearDraft() => db.remove('active_workout');
  Future<bool> rename(String value) => db.setString('name', value);
  List<Map<String, dynamic>> get sessions =>
      (jsonDecode(db.getString('workouts') ?? '[]') as List)
          .cast<Map<String, dynamic>>();
  List<String> get favorites => db.getStringList('favorites') ?? [];
  bool isFavorite(String id) => favorites.contains(id);
  Future<void> toggleFavorite(String id) async {
    final next = favorites.toSet();
    next.contains(id) ? next.remove(id) : next.add(id);
    await db.setStringList('favorites', next.toList());
  }

  List<Map<String, dynamic>> get routines =>
      (jsonDecode(db.getString('routines') ?? '[]') as List)
          .cast<Map<String, dynamic>>();
  Future<void> saveRoutine(String name, List<String> ids) async {
    final all = routines;
    all.removeWhere((r) => r['name'] == name);
    all.add({'name': name, 'ids': ids, 'sets': 3, 'reps': 10, 'rest': 90});
    await db.setString('routines', jsonEncode(all));
  }

  Future<void> updateRoutine(Map<String, dynamic> routine) async {
    final all = routines;
    all.removeWhere((r) => r['name'] == routine['name']);
    all.add(routine);
    await db.setString('routines', jsonEncode(all));
  }

  Future<bool> saveWorkout({
    required String name,
    required List<Map<String, dynamic>> exercises,
    required int duration,
  }) async {
    final all = sessions;
    all.insert(0, {
      'name': name,
      'exercises': exercises,
      'duration': duration,
      'date': DateTime.now().toIso8601String(),
    });
    return db.setString('workouts', jsonEncode(all));
  }

  Future<void> deleteRoutine(String name) async {
    final all = routines..removeWhere((r) => r['name'] == name);
    await db.setString('routines', jsonEncode(all));
  }

  Future<bool> save(
    Entry e,
    int reps,
    bool manual, {
    double weight = 0,
    int duration = 0,
  }) async {
    final all = sessions;
    all.insert(0, {
      'id': e.id,
      'title': e.title,
      'reps': reps,
      'weight': weight,
      'duration': duration,
      'manual': manual,
      'date': DateTime.now().toIso8601String(),
    });
    return db.setString('workouts', jsonEncode(all));
  }
}

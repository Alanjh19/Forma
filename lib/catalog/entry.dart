import 'dart:convert';

import 'package:flutter/services.dart';

import 'exercise.dart';

class Entry {
  Entry(Map<String, dynamic> row)
    : id = row['id'],
      name = row['name'],
      group = row['group'],
      cal = row['cal'],
      gym = row['gym'],
      steps = List<String>.from(row['steps']),
      images = List<String>.from(row['images'])
          .map((s) => 'assets/repdb/$s')
          .toList();
  final String id, name, group;
  final bool cal, gym;
  final List<String> steps, images;
  Exercise? get tracker => switch (id) {
    'bodyweight-squat' => Exercise.squat,
    'bicep-curl' => Exercise.curl,
    'push-up' => Exercise.push,
    _ => null,
  };
  String get title => tracker?.title ?? name;
  static Future<List<Entry>> load() async {
    final json = await rootBundle.loadString('assets/repdb/index.json');
    return (jsonDecode(json) as List).map((row) => Entry(row)).toList();
  }
}

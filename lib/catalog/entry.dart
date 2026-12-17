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
      images = List<String>.from(row['images'])
          .map((s) => 'assets/exercises/$s')
          .toList();
  final String id, name, group;
  final bool cal, gym;
  final List<String> images;
  Exercise? get tracker => switch (id) {
    'bodyweight-squat' => Exercise.squat,
    'biceps-curl' => Exercise.curl,
    'push-up' => Exercise.push,
    _ => null,
  };
  String get title => tracker?.title ?? name;
  static Future<List<Entry>> load() async {
    final json = await rootBundle.loadString('assets/exercises/index.json');
    return (jsonDecode(json) as List).map((row) => Entry(row)).toList();
  }
}

String normalize(String s) => s
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u');

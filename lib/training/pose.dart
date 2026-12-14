import 'dart:math';

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../catalog/exercise.dart';

typedef Joint = PoseLandmarkType;
double? jointAngle(Pose pose, Exercise exercise) {
  final legs = exercise == Exercise.squat;
  final sides = legs
      ? [
          [Joint.leftHip, Joint.leftKnee, Joint.leftAnkle],
          [Joint.rightHip, Joint.rightKnee, Joint.rightAnkle],
        ]
      : [
          [Joint.leftShoulder, Joint.leftElbow, Joint.leftWrist],
          [Joint.rightShoulder, Joint.rightElbow, Joint.rightWrist],
        ];
  for (final side in sides) {
    final points = side
        .map((key) => pose.landmarks[key])
        .whereType<PoseLandmark>()
        .toList();
    if (points.length != 3 || points.any((p) => p.likelihood < 0.75)) continue;
    final [a, b, c] = points;
    final diff = atan2(a.y - b.y, a.x - b.x) - atan2(c.y - b.y, c.x - b.x);
    return acos(cos(diff)) * 180 / pi;
  }
  return null;
}

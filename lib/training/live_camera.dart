import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../catalog/exercise.dart';
import 'pose.dart';

class LiveCamera extends StatefulWidget {
  const LiveCamera(this.exercise, this.onAngle, {super.key});
  final Exercise exercise;
  final ValueChanged<double?> onAngle;
  @override
  State<LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<LiveCamera> {
  final detector = PoseDetector(options: PoseDetectorOptions());
  CameraController? camera;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    open();
  }

  Future<void> open() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      final lens = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final ctrl = CameraController(
        lens,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      camera = ctrl;
      await ctrl.initialize();
      if (!mounted) return;
      await ctrl.startImageStream((frame) async {
        if (busy || !mounted || error != null) return;
        busy = true;
        try {
          if (frame.planes.length != 1) throw UnsupportedError('NV21');
          final plane = frame.planes.first;
          final input = InputImage.fromBytes(
            bytes: plane.bytes,
            metadata: InputImageMetadata(
              size: Size(frame.width.toDouble(), frame.height.toDouble()),
              rotation: InputImageRotationValue.fromRawValue(
                lens.sensorOrientation,
              )!,
              format: InputImageFormat.nv21,
              bytesPerRow: plane.bytesPerRow,
            ),
          );
          final poses = await detector.processImage(input);
          if (mounted) {
            widget.onAngle(
              poses.isEmpty ? null : jointAngle(poses.first, widget.exercise),
            );
          }
        } catch (e) {
          if (mounted) {
            setState(
              () =>
                  error = 'No se pudo analizar la imagen. Usa el modo manual.',
            );
          }
        } finally {
          busy = false;
        }
      });
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(
          () => error =
              'Cámara no disponible. Revisa el permiso o usa el modo manual.',
        );
      }
    }
  }

  @override
  void dispose() {
    camera?.dispose();
    detector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (error != null) return Center(child: Text(error!));
    if (camera?.value.isInitialized != true) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(child: CameraPreview(camera!));
  }
}

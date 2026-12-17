import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../catalog/exercise.dart';
import 'pose.dart';
import 'overlay.dart';

class LiveCamera extends StatefulWidget {
  const LiveCamera(this.exercise, this.onRep, this.reps, {super.key});
  final Exercise exercise;
  final VoidCallback onRep;
  final int reps;
  @override
  State<LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<LiveCamera> {
  late final coach = Coach(widget.exercise);
  Reading reading = Coach.waiting;
  Size inputSize = Size.zero;
  bool mirror = false;
  late final AppLifecycleListener lifecycle;
  bool paused = false;
  List<CameraDescription> lenses = const [];
  CameraLensDirection? preferredLens;
  bool switching = false;
  Future<void> retry() async {
    if (switching || paused) return;
    final old = camera;
    setState(() {
      camera = null;
      error = null;
      reading = coach.reset();
    });
    await old?.dispose();
    if (mounted && !paused) await open();
  }

  void suspend() {
    paused = true;
    final old = camera;
    camera = null;
    old?.dispose();
    setState(() => reading = coach.reset());
  }

  void resume() {
    if (!paused) return;
    paused = false;
    error = null;
    open();
  }

  final detector = PoseDetector(options: PoseDetectorOptions());
  CameraController? camera;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onPause: suspend, onResume: resume);
    open();
  }

  Future<void> open() async {
    try {
      final cameras = await availableCameras();
      if (!mounted || paused || camera != null) return;
      lenses = cameras;
      final wanted = preferredLens ?? CameraLensDirection.front;
      final lens = cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => cameras.first,
      );
      preferredLens = lens.lensDirection;
      final ctrl = CameraController(
        lens,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      mirror = lens.lensDirection == CameraLensDirection.front;
      camera = ctrl;
      await ctrl.initialize();
      if (!mounted || camera != ctrl) return;
      await ctrl.startImageStream((frame) async {
        if (busy || !mounted || camera != ctrl || error != null) return;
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
          if (!mounted || camera != ctrl) return;
          final rotated = lens.sensorOrientation % 180 != 0;
          inputSize = rotated
              ? Size(frame.height.toDouble(), frame.width.toDouble())
              : Size(frame.width.toDouble(), frame.height.toDouble());
          final next = coach.read(poses.firstOrNull, inputSize);
          if (next != reading) setState(() => reading = next);
          if (next.counted) {
            HapticFeedback.selectionClick();
            widget.onRep();
          }
        } catch (e) {
          if (mounted && !paused && camera == ctrl) {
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
      if (mounted && !paused) {
        setState(
          () => error =
              'Cámara no disponible. Revisa el permiso o usa el modo manual.',
        );
      }
    }
  }

  Future<void> switchCamera() async {
    if (switching || lenses.length < 2 || camera == null) return;
    switching = true;
    final old = camera;
    camera = null;
    try {
      if (old!.value.isStreamingImages) await old.stopImageStream();
      await old.dispose();
      preferredLens = preferredLens == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;
      if (mounted) {
        setState(() {
          reading = coach.reset();
          error = null;
        });
      }
      await open();
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudo cambiar la cámara.');
      }
    } finally {
      switching = false;
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    camera?.dispose();
    detector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_outlined, size: 36),
            const SizedBox(height: 12),
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar cámara'),
            ),
          ],
        ),
      );
    }
    if (camera?.value.isInitialized != true) {
      return const Center(child: CircularProgressIndicator());
    }
    final alert = reading.warning != null;
    final color = alert
        ? adjust
        : reading.accepted
        ? good
        : Colors.white;
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ColoredBox(
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: CameraPreview(
                      camera!,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: JointOverlay(reading, inputSize, mirror),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          '${widget.reps} rep.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (lenses.length > 1)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: IconButton.filledTonal(
                        tooltip: 'Cambiar cámara',
                        onPressed: switching ? null : switchCamera,
                        icon: const Icon(Icons.cameraswitch),
                      ),
                    ),
                  if (reading.angle != null)
                    Positioned(
                      top: lenses.length > 1 ? 64 : 10,
                      right: 10,
                      child: ColoredBox(
                        color: Colors.black87,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            '${widget.exercise == Exercise.squat ? "Rodilla" : "Codo"} ${reading.angle!.round()}°',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: ColoredBox(
                      color: Colors.black87,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Icon(
                              alert
                                  ? Icons.warning_amber
                                  : reading.accepted
                                  ? Icons.check_circle_outline
                                  : Icons.center_focus_strong,
                              color: color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                reading.message,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Text(
          'Verde · alineación observada   /   Rojo · revisa la zona',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
        const Text(
          'Guía aproximada de perfil. No evalúa toda la técnica.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

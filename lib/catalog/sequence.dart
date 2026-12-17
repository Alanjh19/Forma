import '../ui/design.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'entry.dart';

class Sequence extends StatefulWidget {
  const Sequence(this.entry, {super.key});
  final Entry entry;
  @override
  State<Sequence> createState() => _SequenceState();
}

class _SequenceState extends State<Sequence> {
  Timer? timer;
  int index = 0;
  bool motionPreferenceRead = false;
  int get length => widget.entry.images.length;
  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionPreferenceRead) return;
    motionPreferenceRead = true;
    if (length > 1 && !MediaQuery.disableAnimationsOf(context)) play();
  }

  void play() {
    timer = Timer.periodic(
      const Duration(milliseconds: 1400),
      (_) => setState(() => index = (index + 1) % length),
    );
  }

  void stop() {
    timer?.cancel();
    timer = null;
  }

  void select(int i) => setState(() {
    stop();
    index = i;
  });
  @override
  void dispose() {
    stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = length == 1
        ? 'Postura'
        : index == 0
        ? 'Inicio'
        : index == length - 1
        ? 'Final'
        : 'Transición';
    return Column(
      children: [
        GestureDetector(
          onHorizontalDragEnd: length == 1
              ? null
              : (d) => select(
                  (index + (d.primaryVelocity! < 0 ? 1 : -1)) % length,
                ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ColoredBox(
              color: Colors.black,
              child: SizedBox(
                width: double.infinity,
                height: (MediaQuery.sizeOf(context).height * .43).clamp(
                  220.0,
                  480.0,
                ),
                child: InteractiveViewer(
                  panEnabled: length == 1,
                  scaleEnabled: length == 1,
                  child: Image.asset(
                    widget.entry.images[index],
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    semanticLabel: '${widget.entry.name}, $label',
                  ),
                ),
              ),
            ),
          ),
        ),
        if (length > 1)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Anterior',
                onPressed: () => select((index - 1) % length),
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton.filled(
                tooltip: timer == null ? 'Reproducir' : 'Pausar',
                onPressed: () => setState(timer == null ? play : stop),
                icon: AnimatedSwitcher(
                  duration: motion(context, 180),
                  child: Icon(
                    timer == null ? Icons.play_arrow : Icons.pause,
                    key: ValueKey(timer == null),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Siguiente',
                onPressed: () => select((index + 1) % length),
                icon: const Icon(Icons.skip_next),
              ),
              Text('$label · ${index + 1}/$length'),
            ],
          ),
      ],
    );
  }
}

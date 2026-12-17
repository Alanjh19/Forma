import 'dial.dart';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../history/store.dart';
import '../ui/design.dart';

const maxRestSeconds = 10 * 60;

String clockLabel(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, "0")}';
typedef RestChoice = ({int seconds, bool start});

Future<RestChoice?> pickDuration(
  BuildContext context,
  Store store,
  int initial, {
  bool canStart = false,
  bool defaults = false,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final choice = await showModalBottomSheet<RestChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: motion(context, 325),
      reverseDuration: motion(context, 220),
    ),
    builder: (_) => RestSheet(
      initial: initial,
      canStart: canStart,
      recents: store.recentRests,
      defaults: defaults,
    ),
  );
  if (choice != null) {
    await store.rememberRest(choice.seconds, makeDefault: defaults);
  }
  return choice;
}

class RestField extends StatelessWidget {
  const RestField(this.controller, this.store, {super.key});
  final TextEditingController controller;
  final Store store;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (_, v, child) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Descanso'),
      trailing: Text(
        clockLabel(int.parse(v.text)),
        style: digits.copyWith(fontSize: 20),
      ),
      onTap: () async {
        final result = await pickDuration(context, store, int.parse(v.text));
        if (context.mounted && result != null) {
          controller.text = result.seconds.toString();
        }
      },
    ),
  );
}

class RestSheet extends StatefulWidget {
  const RestSheet({
    required this.initial,
    required this.canStart,
    required this.defaults,
    required this.recents,
    super.key,
  });
  final int initial;
  final bool canStart, defaults;
  final List<int> recents;
  @override
  State<RestSheet> createState() => _RestSheetState();
}

class _RestSheetState extends State<RestSheet> {
  late int value = widget.initial.clamp(0, maxRestSeconds);
  void preset(int n) {
    setState(() => value = n);
    HapticFeedback.selectionClick();
  }

  void finish(bool start) {
    HapticFeedback.lightImpact();
    Navigator.pop(context, (seconds: value, start: start));
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w600);
    return Material(
      color: panel,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: Colors.white24,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Glass(
                    strong: true,
                    child: IconButton(
                      tooltip: 'Cancelar',
                      icon: const Icon(CupertinoIcons.xmark, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Descanso',
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  ),
                  Glass(
                    strong: true,
                    radius: 24,
                    child: IconButton(
                      tooltip: widget.canStart ? 'Iniciar descanso' : 'Aplicar',
                      onPressed: widget.canStart && value == 0
                          ? null
                          : () => finish(widget.canStart),
                      icon: Icon(
                        widget.canStart
                            ? CupertinoIcons.play_fill
                            : CupertinoIcons.check_mark,
                      ),
                    ),
                  ),
                ],
              ),
              Dial(value, preset, max: maxRestSeconds, stepSeconds: 15),
              const SizedBox(height: 16),
              Glass(
                radius: 19,
                strong: true,
                child: ListTile(
                  onTap: () => finish(false),
                  title: Text(
                    widget.defaults
                        ? 'Usar por defecto'
                        : widget.canStart
                        ? 'Aplicar sin iniciar'
                        : 'Aplicar duración',
                  ),
                  subtitle: Text(
                    widget.defaults
                        ? 'Sesiones libres y nuevas rutinas'
                        : 'Entre series · máximo 10 min',
                  ),
                  trailing: AnimatedSwitcher(
                    duration: motion(context, 160),
                    child: Text(
                      clockLabel(value),
                      key: ValueKey(value),
                      style: digits.copyWith(fontSize: 22),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Tiempos rápidos', style: style),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final n in [30, 60, 90, 120])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Glass(
                            strong: true,
                            radius: 100,
                            child: Material(
                              type: MaterialType.transparency,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => preset(n),
                                child: AnimatedContainer(
                                  duration: motion(context, 160),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: n == value
                                        ? Colors.white.withValues(alpha: .92)
                                        : Colors.transparent,
                                    border: n == value
                                        ? Border.all(
                                            color: Colors.white,
                                            width: 1.2,
                                          )
                                        : null,
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      child: Text(
                                        clockLabel(n),
                                        style: digits.copyWith(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w600,
                                          color: n == value
                                              ? Colors.black
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (widget.recents.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('Recientes', style: style),
                for (final n in widget.recents)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      clockLabel(n),
                      style: digits.copyWith(fontSize: 27),
                    ),
                    trailing: const Icon(CupertinoIcons.arrow_counterclockwise),
                    onTap: () => preset(n),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

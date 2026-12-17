import 'dart:ui';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design.dart';

/// Native, lightweight take on the attached glass icon control. It keeps a
/// generous hit target and a small spring-like heart response without WebGL.
class FavoriteIconButton extends StatelessWidget {
  const FavoriteIconButton({
    required this.selected,
    required this.onPressed,
    super.key,
  });
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: selected,
    label: selected ? 'Quitar de favoritos' : 'Guardar en favoritos',
    child: Material(
      type: MaterialType.transparency,
      child: InkResponse(
        onTap: onPressed,
        radius: 27,
        containedInkWell: true,
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: motion(context, 200),
          curve: Curves.easeOutCubic,
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? Colors.white.withValues(alpha: .12)
                : Colors.black,
            border: Border.all(
              color: selected ? Colors.white54 : Colors.white24,
            ),
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: motion(context, 230),
              transitionBuilder: (child, animation) => RotationTransition(
                turns: Tween(begin: -.08, end: 0.0).animate(animation),
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: Icon(
                selected ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                key: ValueKey(selected),
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Compact elastic switch adapted to Flutter's semantics and touch targets.
class SquishSwitch extends StatelessWidget {
  const SquishSwitch({required this.value, required this.onChanged, super.key});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    button: true,
    child: GestureDetector(
      onTap: () => onChanged(!value),
      onHorizontalDragUpdate: (details) {
        final next = details.localPosition.dx >= 28;
        if (next != value) {
          HapticFeedback.selectionClick();
          onChanged(next);
        }
      },
      child: SizedBox(
        width: 56,
        height: 48,
        child: Center(
          child: AnimatedContainer(
            duration: motion(context, 230),
            curve: Curves.easeOutBack,
            width: 50,
            height: 30,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? Colors.white : const Color(0xff262629),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: AnimatedAlign(
              duration: motion(context, 230),
              curve: Curves.easeOutBack,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: motion(context, 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? Colors.black : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Targets extends StatelessWidget {
  const Targets(this.sets, this.reps, {super.key});
  final TextEditingController sets, reps;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _step('Series', sets, 10),
      const SizedBox(height: 14),
      _step('Repeticiones', reps, 999),
    ],
  );
  Widget _step(String title, TextEditingController field, int max) =>
      ValueListenableBuilder(
        valueListenable: field,
        builder: (context, value, _) {
          final n =
              int.tryParse(
                RegExp(r'\d+').firstMatch(value.text)?.group(0) ?? '',
              ) ??
              1;
          void change(int delta) {
            field.text = (n + delta).clamp(1, max).toString();
            HapticFeedback.selectionClick();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title),
              const SizedBox(height: 6),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Reducir $title',
                    onPressed: n > 1 ? () => change(-1) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: motion(context, 140),
                        child: Text(
                          value.text,
                          key: ValueKey(value.text),
                          style: digits.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Aumentar $title',
                    onPressed: n < max ? () => change(1) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ],
          );
        },
      );
}

class Dock extends StatelessWidget {
  const Dock(this.index, this.select, {super.key});
  final int index;
  final ValueChanged<int> select;
  static const items = [
    (CupertinoIcons.house_fill, 'Hoy'),
    (CupertinoIcons.square_stack_3d_up_fill, 'Rutinas'),
    (CupertinoIcons.timer, 'Reloj'),
    (CupertinoIcons.calendar, 'Calendario'),
  ];
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(14, 6, 14, 12),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: Colors.white24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xbc242426), Color(0xef080809)],
              ),
            ),
            child: Row(
              children: [
                for (final (i, item) in items.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == i,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (index != i) {
                            HapticFeedback.selectionClick();
                            select(i);
                          }
                        },
                        child: AnimatedContainer(
                          duration: motion(context, 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 3,
                          ),
                          decoration: BoxDecoration(
                            color: index == i
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(34),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$1,
                                size: 22,
                                color: index == i
                                    ? Colors.black
                                    : Colors.white70,
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.$2,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: index == i
                                        ? Colors.black
                                        : Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

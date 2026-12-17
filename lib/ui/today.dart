import 'package:flutter/material.dart';

import 'design.dart';
import '../history/store.dart';

class Today extends StatelessWidget {
  const Today(this.store, this.open, {super.key});
  final Store store;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final days = List.generate(
      7,
      (i) => DateTime(start.year, start.month, start.day + i),
    );
    final sessions = store.sessions.where((s) {
      final date = DateTime.tryParse(s['date'] ?? '')?.toLocal();
      return date != null && !date.isBefore(start) && !date.isAfter(now);
    }).toList();
    final total = sessions.fold<int>(
      0,
      (sum, s) => sum + (s['duration'] as int? ?? 0),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, d) in days.indexed)
              Column(
                children: [
                  Text(
                    ['L', 'M', 'X', 'J', 'V', 'S', 'D'][i],
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: now.weekday == i + 1 ? Colors.white : panel,
                    ),
                    child: Text(
                      '${d.day}',
                      style: TextStyle(
                        color: now.weekday == i + 1
                            ? Colors.black
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    Icons.circle,
                    size: 5,
                    color:
                        sessions.any(
                          (s) => DateUtils.isSameDay(
                            DateTime.parse(s['date']).toLocal(),
                            d,
                          ),
                        )
                        ? Colors.white
                        : Colors.transparent,
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final height =
                (constraints.maxWidth * .68).clamp(236.0, 300.0) *
                textScale.clamp(1.0, 1.6);
            return ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                height: height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/exercises/squat-end.webp',
                      fit: BoxFit.cover,
                      alignment: const Alignment(.75, .35),
                    ),
                    const ColoredBox(color: Color(0x33000000)),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [panel, panel, Color(0x001c1c1e)],
                            stops: [0, .44, .72],
                          ),
                        ),
                      ),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.transparent,
                              panel,
                              panel,
                            ],
                            stops: [0, .73, .85, 1],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ESTA SEMANA',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${sessions.length}',
                            style: digits.copyWith(
                              fontSize: 60,
                              height: 1,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -2,
                            ),
                          ),
                          Text(
                            '${sessions.length == 1 ? "sesión" : "sesiones"} · ${total ~/ 60} min',
                          ),
                          const Spacer(),
                          Glass(
                            child: TextButton.icon(
                              onPressed: open,
                              icon: const Icon(
                                Icons.north_east_rounded,
                                size: 17,
                              ),
                              label: const Text('Historial'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

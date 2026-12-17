import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'entry.dart';
import '../ui/design.dart';

class RoutinePicker extends StatefulWidget {
  const RoutinePicker(
    this.entries,
    this.favorites, {
    this.title = 'Elige ejercicios',
    this.initialSelection = const [],
    super.key,
  });
  final List<Entry> entries;
  final List<String> favorites;
  final String title;
  final List<String> initialSelection;
  @override
  State<RoutinePicker> createState() => _RoutinePickerState();
}

class _RoutinePickerState extends State<RoutinePicker> {
  late final selected = widget.initialSelection
      .where((id) => widget.entries.any((e) => e.id == id))
      .toSet();
  final search = TextEditingController();
  String query = '';
  int category = 0;
  bool selectedOnly = false, favoritesOnly = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<Entry> _visibleEntries() {
    final items = widget.entries.where((e) {
      final categoryMatch = switch (category) {
        1 => e.gym,
        2 => e.cal,
        3 => e.tracker != null,
        _ => true,
      };
      return categoryMatch &&
          (!selectedOnly || selected.contains(e.id)) &&
          (!favoritesOnly || widget.favorites.contains(e.id)) &&
          normalize('${e.title} ${e.group}').contains(query);
    }).toList();
    if (selectedOnly) {
      final order = {for (final (i, id) in selected.indexed) id: i};
      items.sort((a, b) => order[a.id]!.compareTo(order[b.id]!));
    }
    return items;
  }

  void _toggle(Entry entry) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!selected.add(entry.id)) selected.remove(entry.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleEntries();
    return Material(
      color: panel,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 18, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Elige en el orden que entrenarás',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: motion(context, 170),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected.isEmpty
                            ? const Color(0xff101012)
                            : const Color(0xff242426),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: selected.isEmpty
                              ? Colors.white24
                              : Colors.white54,
                        ),
                      ),
                      child: Text(
                        '${selected.length} elegidos',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final (i, label) in [
                      'Todos',
                      'Gimnasio',
                      'Calistenia',
                      'Cámara',
                    ].indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterPill(
                          label: label,
                          icon: [
                            Icons.grid_view_rounded,
                            Icons.fitness_center_rounded,
                            Icons.accessibility_new_rounded,
                            Icons.videocam_rounded,
                          ][i],
                          selected: category == i && !selectedOnly,
                          onTap: () => setState(() {
                            category = i;
                            selectedOnly = false;
                          }),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterPill(
                        label: 'Lista ${selected.length}',
                        icon: Icons.checklist_rounded,
                        selected: selectedOnly,
                        onTap: () =>
                            setState(() => selectedOnly = !selectedOnly),
                      ),
                    ),
                    _FilterPill(
                      label: 'Favoritos',
                      icon: Icons.favorite_border_rounded,
                      selected: favoritesOnly,
                      onTap: () =>
                          setState(() => favoritesOnly = !favoritesOnly),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            query.isEmpty
                                ? selectedOnly
                                      ? 'Aún no has añadido ejercicios. Vuelve a Todos para elegir.'
                                      : favoritesOnly
                                      ? 'No hay favoritos en este filtro.'
                                      : 'No hay ejercicios disponibles en este filtro.'
                                : 'Sin resultados. Prueba otra búsqueda.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: muted),
                          ),
                        ),
                      )
                    : ListView.separated(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: 96,
                          color: Color(0x553f3f42),
                        ),
                        itemBuilder: (context, i) {
                          final entry = items[i];
                          final order = selected.toList().indexOf(entry.id);
                          return SizedBox(
                            height: 98,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 80,
                                  height: 84,
                                  child: Image.asset(
                                    entry.images.last,
                                    fit: BoxFit.contain,
                                    cacheWidth: 190,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _toggle(entry),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          entry.group,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _SelectionMark(
                                  selected: order >= 0,
                                  order: order + 1,
                                  onTap: () => _toggle(entry),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xdd171719),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white30),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search_rounded),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: search,
                                  style: const TextStyle(fontSize: 14),
                                  textInputAction: TextInputAction.search,
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    filled: false,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    hintText: 'Buscar ejercicio o músculo',
                                    hintStyle: const TextStyle(
                                      color: muted,
                                      fontSize: 14,
                                    ),
                                    suffixIcon: query.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: 'Limpiar búsqueda',
                                            onPressed: () => setState(() {
                                              query = '';
                                              search.clear();
                                            }),
                                            icon: const Icon(
                                              Icons.close_rounded,
                                            ),
                                          ),
                                  ),
                                  onChanged: (value) => setState(
                                    () => query = normalize(value.trim()),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: selected.isEmpty
                            ? null
                            : () => Navigator.pop(context, selected.toList()),
                        child: AnimatedSwitcher(
                          duration: motion(context, 180),
                          child: Text(
                            selected.isEmpty
                                ? 'Elige al menos un ejercicio'
                                : 'Continuar · ${selected.length}',
                            key: ValueKey(selected.length),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? Colors.white : const Color(0xff111113),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? Colors.white : Colors.white24),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.black : Colors.white70,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SelectionMark extends StatelessWidget {
  const _SelectionMark({
    required this.selected,
    required this.order,
    required this.onTap,
  });
  final bool selected;
  final int order;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: selected
        ? 'Quitar de la lista, posición $order'
        : 'Añadir ejercicio',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 52,
        child: Center(
          child: AnimatedContainer(
            duration: motion(context, 180),
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Colors.white : Colors.white54,
                width: 1.5,
              ),
            ),
            child: AnimatedSwitcher(
              duration: motion(context, 160),
              child: selected
                  ? Text(
                      '$order',
                      key: ValueKey(order),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : const Icon(
                      Icons.add_rounded,
                      key: ValueKey('add'),
                      size: 19,
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

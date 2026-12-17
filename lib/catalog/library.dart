import 'dart:ui';

import '../ui/controls.dart';
import '../ui/design.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../history/store.dart';
import '../training/session.dart';
import 'entry.dart';
import 'sequence.dart';

class Library extends StatefulWidget {
  const Library(this.store, {super.key});
  final Store store;
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  late final data = Entry.load();
  final search = TextEditingController();
  String filter = 'Todos', query = '', group = 'Todos';
  bool favoritesOnly = false, cameraOnly = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _showFilters(List<Entry> entries) async {
    final groups = entries.map((e) => e.group).toSet().toList()..sort();
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            'Filtrar por grupo',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (final item in ['Todos', ...groups])
            ListTile(
              title: Text(item),
              trailing: item == group ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, item),
            ),
        ],
      ),
    );
    if (choice != null && mounted) setState(() => group = choice);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FutureBuilder<List<Entry>>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('No se pudo abrir el catálogo local.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final catalog = snapshot.data!;
        final items = catalog.where((e) {
          final matchesType = switch (filter) {
            'Gimnasio' => e.gym,
            'Calistenia' => e.cal,
            _ => true,
          };
          return matchesType &&
              (!favoritesOnly || widget.store.isFavorite(e.id)) &&
              (!cameraOnly || e.tracker != null) &&
              (group == 'Todos' || e.group == group) &&
              normalize(
                '${e.title} ${e.name} ${e.group} ${e.id.replaceAll('-', ' ')}',
              ).contains(query);
        }).toList();
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    _CircleAction(
                      tooltip: 'Volver',
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    _CircleAction(
                      tooltip: favoritesOnly
                          ? 'Mostrar todos'
                          : 'Ver favoritos',
                      icon: favoritesOnly
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      selected: favoritesOnly,
                      onTap: () =>
                          setState(() => favoritesOnly = !favoritesOnly),
                    ),
                    const SizedBox(width: 10),
                    _CircleAction(
                      tooltip: 'Filtrar por grupo muscular',
                      icon: Icons.tune_rounded,
                      selected: group != 'Todos',
                      onTap: () => _showFilters(catalog),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        'Ejercicios',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.2,
                            ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: AnimatedSwitcher(
                        duration: motion(context, 180),
                        child: Text(
                          '${items.length}',
                          key: ValueKey(items.length),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: muted,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: _SegmentedFilter(
                  value: filter,
                  onChanged: (value) => setState(() => filter = value),
                ),
              ),
              if (group != 'Todos' || favoritesOnly || cameraOnly)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            if (group != 'Todos') group,
                            if (favoritesOnly) 'Favoritos',
                            if (cameraOnly) 'Con cámara',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          group = 'Todos';
                          favoritesOnly = false;
                          cameraOnly = false;
                        }),
                        child: const Text('Limpiar'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(30),
                          child: Text(
                            query.isEmpty
                                ? 'No hay ejercicios con estos filtros.'
                                : 'Sin resultados. Prueba otra búsqueda.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: muted),
                          ),
                        ),
                      )
                    : ListView.separated(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: 104,
                          color: Color(0x553f3f42),
                        ),
                        itemBuilder: (context, i) {
                          final e = items[i];
                          final favorite = widget.store.isFavorite(e.id);
                          return SizedBox(
                            height: 112,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 92,
                                  height: 92,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        e.images.last,
                                        fit: BoxFit.contain,
                                        cacheWidth: 220,
                                      ),
                                      if (e.tracker != null)
                                        Align(
                                          alignment: Alignment.bottomRight,
                                          child: Container(
                                            width: 28,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: .82,
                                              ),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white38,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 19,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => Detail(e, widget.store),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            e.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -.25,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            e.group,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              color: muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                FavoriteIconButton(
                                  selected: favorite,
                                  onPressed: () async {
                                    HapticFeedback.selectionClick();
                                    await widget.store.toggleFavorite(e.id);
                                    if (mounted) setState(() {});
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Container(
                            height: 58,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xdd171719),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(color: Colors.white38),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.search_rounded, size: 24),
                                const SizedBox(width: 12),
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
                                              onPressed: () {
                                                search.clear();
                                                setState(() => query = '');
                                              },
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
                    ),
                    const SizedBox(width: 10),
                    _CircleAction(
                      tooltip: cameraOnly
                          ? 'Mostrar todos los ejercicios'
                          : 'Ejercicios compatibles con cámara',
                      icon: Icons.videocam_rounded,
                      selected: cameraOnly,
                      onTap: () => setState(() => cameraOnly = !cameraOnly),
                      size: 58,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.selected = false,
    this.size = 52,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  final double size;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: motion(context, 180),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: selected ? Colors.white : const Color(0xcc171719),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white38),
          ),
          child: Icon(
            icon,
            color: selected ? Colors.black : Colors.white,
            size: 23,
          ),
        ),
      ),
    ),
  );
}

class _SegmentedFilter extends StatelessWidget {
  const _SegmentedFilter({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  static const filters = ['Todos', 'Gimnasio', 'Calistenia'];
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(32),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        height: 58,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: const Color(0xd9161618),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white38),
        ),
        child: Row(
          children: [
            for (final item in filters)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == item,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(item);
                    },
                    child: AnimatedContainer(
                      duration: motion(context, 190),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == item
                            ? const Color(0xff363638)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(28),
                        border: value == item
                            ? Border.all(color: Colors.white24)
                            : null,
                      ),
                      child: Text(
                        item,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: value == item
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class Detail extends StatelessWidget {
  const Detail(this.e, this.store, {super.key});
  final Entry e;
  final Store store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ejercicio')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () async {
            if (store.draft != null) {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('¿Reemplazar sesión pendiente?'),
                  content: const Text('Se perderá el avance sin guardar.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Reemplazar'),
                    ),
                  ],
                ),
              );
              if (ok != true || !context.mounted) return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => Session(e, store)),
            );
          },
          child: const Text('Empezar serie'),
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(e.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Sequence(e),
        const SizedBox(height: 10),
        Text(
          e.group,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          e.tracker == null
              ? 'Registro manual'
              : 'Registro manual o con cámara',
        ),
        const SizedBox(height: 8),
        const Text('Ilustraciones generadas con IA sin revisión profesional.'),
      ],
    ),
  );
}

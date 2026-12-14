import 'package:flutter/material.dart';

import '../history/store.dart';
import '../training/session.dart';
import 'entry.dart';

class Library extends StatefulWidget {
  const Library(this.store, {super.key});
  final Store store;
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  late final data = Entry.load();
  String filter = 'Todos', query = '';
  String normalize(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ejercicios')),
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
        final items = snapshot.data!.where((e) {
          final matches = switch (filter) {
            'Gimnasio' => e.gym,
            'Calistenia' => e.cal,
            'Cámara' => e.tracker != null,
            _ => true,
          };
          return matches &&
              normalize(
                '${e.title} ${e.name} ${e.group} ${e.id.replaceAll("-", " ")}',
              ).contains(query);
        }).toList();
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Ejercicio o zona muscular',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (s) => setState(() => query = normalize(s.trim())),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in [
                      'Todos',
                      'Gimnasio',
                      'Calistenia',
                      'Cámara',
                    ])
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(f),
                          selected: f == filter,
                          onSelected: (_) => setState(() => filter = f),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                items.isEmpty
                    ? 'Sin resultados. Prueba otra búsqueda.'
                    : '${items.length} ejercicios',
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final e = items[i];
                    return ListTile(
                      minVerticalPadding: 14,
                      leading: Image.asset(
                        e.images.last,
                        width: 64,
                        cacheWidth: 160,
                      ),
                      title: Text(e.title),
                      subtitle: Text(e.group),
                      trailing: Icon(
                        e.tracker == null
                            ? Icons.chevron_right
                            : Icons.videocam_outlined,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Detail(e, widget.store),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class Detail extends StatelessWidget {
  const Detail(this.e, this.store, {super.key});
  final Entry e;
  final Store store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(e.group)),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Session(e, store)),
          ),
          child: const Text('Empezar serie'),
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(e.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (i, path) in e.images.indexed)
              Expanded(
                child: Column(
                  children: [
                    InteractiveViewer(
                      child: Image.asset(
                        path,
                        semanticLabel: e.name,
                        height: e.images.length == 1 ? 260 : null,
                      ),
                    ),
                    if (e.images.length > 1)
                      Text(i == 0 ? 'Inicio' : 'Posición final'),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          e.tracker == null
              ? 'Registro manual'
              : 'Registro manual o con cámara',
        ),
        if (e.steps.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Ver instrucciones'),
            children: [
              for (final (i, step) in e.steps.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${i + 1}'),
                  title: Text(step),
                ),
            ],
          ),
        const Text('Ilustraciones de RepDB · repdb.co'),
      ],
    ),
  );
}

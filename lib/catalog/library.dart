import 'package:flutter/material.dart';

import '../history/store.dart';
import '../training/session.dart';
import 'exercise.dart';

class Library extends StatelessWidget {
  const Library(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ejercicios')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final e in Exercise.values)
          Card(
            child: ListTile(
              leading: const Icon(Icons.fitness_center),
              title: Text(e.title),
              subtitle: Text(e.group),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => Detail(e, store)),
              ),
            ),
          ),
      ],
    ),
  );
}

class Detail extends StatelessWidget {
  const Detail(this.e, this.store, {super.key});
  final Exercise e;
  final Store store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(e.title)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Cómo hacerlo', style: Theme.of(context).textTheme.headlineMedium),
        for (final (i, step) in [e.start, e.middle, e.end].indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(step),
          ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Session(e, store)),
          ),
          child: const Text('Empezar serie'),
        ),
      ],
    ),
  );
}

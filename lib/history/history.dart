import 'package:flutter/material.dart';

import 'store.dart';

class History extends StatelessWidget {
  const History(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) {
    final items = store.sessions;
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: items.isEmpty
          ? const Center(child: Text('Aquí aparecerán tus series'))
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(items[i]),
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog/library.dart';
import 'history/store.dart';
import 'history/history.dart';
import 'profile/profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(Forma(Store(await SharedPreferences.getInstance())));
}

class Forma extends StatelessWidget {
  const Forma(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Forma',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.teal),
    home: Home(store),
  );
}

class Home extends StatefulWidget {
  const Home(this.store, {super.key});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forma'),
        actions: [
          IconButton(
            tooltip: 'Mi perfil',
            onPressed: () => open(Profile(store)),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            store.name.isEmpty ? 'Tu entrenamiento' : 'Hola, ${store.name}',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Series guardadas · ${store.sessions.length}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    store.sessions.firstOrNull ??
                        'Elige un ejercicio para comenzar tu primera serie.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => open(Library(store)),
            icon: const Icon(Icons.fitness_center),
            label: const Text('Elegir ejercicio'),
          ),
          OutlinedButton.icon(
            onPressed: () => open(History(store)),
            icon: const Icon(Icons.history),
            label: const Text('Historial'),
          ),
        ],
      ),
    );
  }
}

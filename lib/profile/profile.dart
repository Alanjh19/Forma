import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../history/store.dart';

class Profile extends StatelessWidget {
  Profile(this.store, {super.key});
  final Store store;
  final form = GlobalKey<FormState>();

  Future<void> _export(BuildContext context) async {
    try {
      final date = DateTime.now();
      final stamp =
          '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
      final bytes = Uint8List.fromList(
        utf8.encode(
          const JsonEncoder.withIndent('  ').convert(store.createBackup()),
        ),
      );
      final result = await FilePicker.saveFile(
        fileName: 'forma-respaldo-$stamp.json',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: 'Guardar respaldo de Forma',
      );
      if (!context.mounted || result == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Respaldo guardado')));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo crear el respaldo')),
        );
      }
    }
  }

  Future<void> _import(BuildContext context) async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Seleccionar respaldo de Forma',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (!context.mounted || files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (!context.mounted) return;
      final decoded = jsonDecode(utf8.decode(bytes));
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reemplazar datos'),
          content: const Text(
            'Este respaldo reemplazará el historial, las rutinas, favoritos y preferencias actuales. Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restaurar'),
            ),
          ],
        ),
      );
      if (!context.mounted || confirmed != true) return;
      await store.restoreBackup(decoded);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Respaldo restaurado. Vuelve al inicio para ver los cambios.',
          ),
        ),
      );
    } on FormatException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo leer el respaldo seleccionado'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    var name = store.name;
    var email = store.db.getString('profile.email') ?? '';
    var goal = store.db.getString('profile.goal') ?? 'Fuerza';
    final registered = email.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: CircleAvatar(
                radius: 38,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                child: name.isEmpty
                    ? const Icon(Icons.person_add_alt_1_rounded, size: 32)
                    : Text(
                        name.characters.first.toUpperCase(),
                        style: const TextStyle(fontSize: 30),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              registered ? 'Tu entrenamiento' : 'Crea tu perfil',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Registro local en este dispositivo',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextFormField(
              initialValue: name,
              maxLength: 30,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Escribe tu nombre' : null,
              onSaved: (v) => name = v!.trim(),
            ),
            TextFormField(
              initialValue: email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (v) =>
                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(v?.trim() ?? '')
                  ? null
                  : 'Revisa tu correo',
              onSaved: (v) => email = v!.trim(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: goal,
              decoration: const InputDecoration(
                labelText: 'Objetivo',
                prefixIcon: Icon(Icons.track_changes),
              ),
              items: [
                for (final g in [
                  'Fuerza',
                  'Resistencia',
                  'Movilidad',
                  'Constancia',
                ])
                  DropdownMenuItem(value: g, child: Text(g)),
              ],
              onChanged: (v) => goal = v!,
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              icon: const Icon(Icons.check_rounded),
              label: Text(
                registered ? 'Guardar cambios' : 'Crear perfil local',
              ),
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                form.currentState!.save();
                final ok =
                    await store.rename(name) &&
                    await store.db.setString('profile.email', email) &&
                    await store.db.setString('profile.goal', goal);
                if (!context.mounted) return;
                if (ok) {
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No se pudo guardar el perfil'),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: null,
              icon: Image.asset('assets/google.png', width: 22),
              label: const Text(
                'Google · Próximamente',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            const SizedBox(height: 26),
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.folder_copy_outlined),
                title: const Text('Respaldo local'),
                children: [
                  ListTile(
                    leading: const Icon(Icons.ios_share),
                    title: const Text('Exportar respaldo'),
                    onTap: () => _export(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Restaurar respaldo'),
                    onTap: () => _import(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

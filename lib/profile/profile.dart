import 'package:flutter/material.dart';

import '../history/store.dart';

class Profile extends StatelessWidget {
  Profile(this.store, {super.key});
  final Store store;
  final form = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    var name = store.name;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              initialValue: store.name,
              decoration: const InputDecoration(labelText: 'Nombre'),
              maxLength: 30,
              validator: (v) => (v ?? '').trim().length < 2
                  ? 'Escribe al menos dos caracteres'
                  : null,
              onSaved: (v) => name = v!.trim(),
            ),
            FilledButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                form.currentState!.save();
                if (await store.rename(name) && context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}

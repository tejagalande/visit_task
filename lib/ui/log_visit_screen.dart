import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../state/visit_provider.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key});

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  Outcome? _outcome;
  String? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.camera, imageQuality: 70, maxWidth: 1280);
      if (x == null) return;
      // Copy to permanent storage (picker path is a temp cache).
      final dir = await getApplicationDocumentsDirectory();
      final dest = p.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(x.path).copy(dest);
      setState(() => _photo = dest);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Camera unavailable')));
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await context.read<VisitProvider>().addVisit(
        shopName: _shop.text,
        outcome: _outcome!,
        note: _note.text,
        photoPath: _photo);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log visit')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _shop,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
                labelText: 'Shop name', border: OutlineInputBorder()),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter shop name' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Outcome>(
            initialValue: _outcome,
            decoration: const InputDecoration(
                labelText: 'Outcome', border: OutlineInputBorder()),
            items: [
              for (final o in Outcome.values)
                DropdownMenuItem(value: o, child: Text(o.label))
            ],
            onChanged: (o) => setState(() => _outcome = o),
            validator: (o) => o == null ? 'Select an outcome' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: 'Note', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          if (_photo != null)
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(_photo!), height: 160, fit: BoxFit.cover)),
          OutlinedButton.icon(
            onPressed: _takePhoto,
            icon: const Icon(Icons.camera_alt),
            label: Text(_photo == null ? 'Add shop photo' : 'Retake photo'),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save visit'),
          ),
        ]),
      ),
    );
  }
}

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../state/visit_provider.dart';
import 'log_visit_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VisitProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text("Today – ${DateFormat('d MMM').format(DateTime.now())}"),
        actions: [
          if (p.syncing)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            IconButton(
              tooltip: 'Sync now',
              icon: const Icon(Icons.sync),
              onPressed: () => p.syncNow(force: true),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const LogVisitScreen())),
      ),
      body: p.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (p.pendingCount > 0)
                Container(
                  width: double.infinity,
                  color: Colors.amber.shade100,
                  padding: const EdgeInsets.all(8),
                  child: Text('${p.pendingCount} visit(s) not synced yet',
                      textAlign: TextAlign.center),
                ),
              Expanded(
                child: p.visits.isEmpty
                    ? const Center(child: Text('No visits logged today'))
                    : RefreshIndicator(
                        onRefresh: () => p.syncNow(force: true),
                        child: ListView.separated(
                          itemCount: p.visits.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) => _VisitTile(p.visits[i]),
                        ),
                      ),
              ),
            ]),
    );
  }
}

class _VisitTile extends StatelessWidget {
  final Visit v;
  const _VisitTile(this.v);

  @override
  Widget build(BuildContext context) {
    final (icon, color, text) = switch (v.status) {
      SyncStatus.synced => (Icons.cloud_done, Colors.green, 'Synced'),
      SyncStatus.syncing => (Icons.cloud_sync, Colors.blue, 'Syncing…'),
      SyncStatus.pending => (Icons.cloud_off, Colors.orange, 'Not synced'),
      SyncStatus.failed => (
          Icons.error_outline,
          Colors.red,
          'Failed (try ${v.attempts}) – will retry'
        ),
    };
    return ListTile(
      leading: v.photoPath != null && File(v.photoPath!).existsSync()
          ? ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.file(File(v.photoPath!),
                  width: 48, height: 48, fit: BoxFit.cover))
          : const CircleAvatar(child: Icon(Icons.store)),
      title: Text(v.shopName),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${v.outcome.label} • ${DateFormat.jm().format(v.createdAt)}'),
        if (v.note.isNotEmpty)
          Text(v.note, maxLines: 2, overflow: TextOverflow.ellipsis),
        Row(children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: color, fontSize: 12)),
        ]),
      ]),
      isThreeLine: true,
    );
  }
}

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../data/visit_repository.dart';
import '../models/visit.dart';
import '../sync/sync_service.dart';

class VisitProvider extends ChangeNotifier with WidgetsBindingObserver {
  final VisitRepository repo;
  late final SyncService sync;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  List<Visit> visits = [];
  bool loading = true;
  bool syncing = false;

  VisitProvider(this.repo, SyncService Function(void Function()) makeSync) {
    sync = makeSync(refresh);
  }

  int get pendingCount =>
      visits.where((v) => v.status != SyncStatus.synced).length;

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    await sync.recoverOnStartup();
    await refresh();
    loading = false;
    notifyListeners();
    _connSub = Connectivity().onConnectivityChanged.listen((r) {
      if (!r.contains(ConnectivityResult.none)) syncNow(force: true);
    });
    syncNow();
  }

  Future<void> refresh() async {
    visits = await repo.today();
    notifyListeners();
  }

  Future<void> addVisit({
    required String shopName,
    required Outcome outcome,
    required String note,
    String? photoPath,
  }) async {
    await repo.insert(Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      photoPath: photoPath,
      createdAt: DateTime.now(),
    ));
    await refresh();
    syncNow(force: true); // fire and forget; saved already
  }

  Future<void> syncNow({bool force = false}) async {
    syncing = true;
    notifyListeners();
    await sync.syncNow(force: force);
    syncing = false;
    await refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    sync.dispose();
    super.dispose();
  }
}

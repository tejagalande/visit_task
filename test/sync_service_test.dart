import 'package:flutter_test/flutter_test.dart';
import 'package:task/data/visit_repository.dart';
import 'package:task/models/visit.dart';
import 'package:task/sync/sync_service.dart';
import 'package:task/sync/visit_api.dart';

class MemoryRepo implements VisitRepository {
  final Map<String, Visit> data = {};
  @override
  Future<void> insert(Visit v) async => data[v.id] = v;
  @override
  Future<void> update(Visit v) async => data[v.id] = v;
  @override
  Future<List<Visit>> today({DateTime? now}) async => data.values.toList();
  @override
  Future<List<Visit>> unsynced() async =>
      data.values.where((v) => v.status != SyncStatus.synced).toList();
  @override
  Future<void> resetStaleSyncing() async {
    for (final v in data.values.toList()) {
      if (v.status == SyncStatus.syncing) {
        data[v.id] = v.copyWith(status: SyncStatus.pending);
      }
    }
  }
}

class FlakyApi implements VisitApi {
  int failFirst;
  int calls = 0;
  final Set<String> received = {};
  FlakyApi(this.failFirst);
  @override
  Future<void> send(Visit v) async {
    calls++;
    if (calls <= failFirst) throw Exception('offline');
    received.add(v.id);
  }
}

Visit visit([String id = 'a']) => Visit(
    id: id,
    shopName: 'Shop',
    outcome: Outcome.sale,
    note: '',
    createdAt: DateTime(2026, 1, 1));

void main() {
  late MemoryRepo repo;
  late DateTime clock;

  SyncService make(FlakyApi api) => SyncService(
      repo: repo, api: api, now: () => clock, maxDelay: const Duration(seconds: 10));

  setUp(() {
    repo = MemoryRepo();
    clock = DateTime(2026, 1, 1, 9);
  });

  test('success marks visit synced', () async {
    await repo.insert(visit());
    final api = FlakyApi(0);
    await make(api).syncNow();
    expect(repo.data['a']!.status, SyncStatus.synced);
    expect(api.received, {'a'});
  });

  test('failure keeps visit and schedules backoff', () async {
    await repo.insert(visit());
    await make(FlakyApi(5)).syncNow();
    final v = repo.data['a']!;
    expect(v.status, SyncStatus.failed);
    expect(v.attempts, 1);
    expect(v.nextRetryAt, clock.add(const Duration(seconds: 2)));
  });

  test('skips visit until backoff elapsed, then retries and succeeds', () async {
    await repo.insert(visit());
    final api = FlakyApi(1);
    final s = make(api);
    await s.syncNow(); // fails
    await s.syncNow(); // too early -> not called
    expect(api.calls, 1);
    clock = clock.add(const Duration(seconds: 3));
    await s.syncNow(); // succeeds
    expect(repo.data['a']!.status, SyncStatus.synced);
    expect(api.calls, 2);
    s.dispose();
  });

  test('backoff is exponential and capped', () {
    final s = make(FlakyApi(0));
    expect(s.backoff(1), const Duration(seconds: 2));
    expect(s.backoff(2), const Duration(seconds: 4));
    expect(s.backoff(3), const Duration(seconds: 8));
    expect(s.backoff(4), const Duration(seconds: 10));
    expect(s.backoff(50), const Duration(seconds: 10));
  });

  test('force ignores backoff', () async {
    await repo.insert(visit());
    final api = FlakyApi(1);
    final s = make(api);
    await s.syncNow();
    await s.syncNow(force: true);
    expect(repo.data['a']!.status, SyncStatus.synced);
    s.dispose();
  });

  test('stale syncing recovered on startup', () async {
    await repo.insert(visit().copyWith(status: SyncStatus.syncing));
    await make(FlakyApi(0)).recoverOnStartup();
    expect(repo.data['a']!.status, SyncStatus.pending);
  });
}

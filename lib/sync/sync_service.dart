import 'dart:async';
import 'dart:math';

import '../data/visit_repository.dart';
import '../models/visit.dart';
import 'visit_api.dart';

typedef Clock = DateTime Function();

class SyncService {
  final VisitRepository repo;
  final VisitApi api;
  final Clock now;
  final Duration baseDelay;
  final Duration maxDelay;
  final void Function()? onChanged;

  bool _running = false;
  Timer? _timer;

  SyncService({
    required this.repo,
    required this.api,
    this.onChanged,
    Clock? now,
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
  }) : now = now ?? DateTime.now;

  /// Capped exponential backoff: base * 2^(attempts-1), capped at maxDelay.
  Duration backoff(int attempts) {
    final ms = baseDelay.inMilliseconds * pow(2, max(0, attempts - 1));
    return Duration(milliseconds: min(ms.toInt(), maxDelay.inMilliseconds));
  }

  /// Sends every visit that is due. [force] ignores backoff (manual sync).
  /// Single-flight: concurrent calls are ignored.
  Future<void> syncNow({bool force = false}) async {
    if (_running) return;
    _running = true;
    try {
      final list = await repo.unsynced();
      for (final v in list) {
        if (!force && v.nextRetryAt != null && v.nextRetryAt!.isAfter(now())) {
          continue;
        }
        await _syncOne(v);
      }
    } finally {
      _running = false;
      await _scheduleNext();
    }
  }

  Future<void> _syncOne(Visit v) async {
    await repo.update(v.copyWith(status: SyncStatus.syncing));
    onChanged?.call();
    try {
      await api.send(v);
      await repo.update(v.copyWith(
          status: SyncStatus.synced, clearError: true, clearRetry: true));
    } catch (e) {
      final attempts = v.attempts + 1;
      await repo.update(v.copyWith(
        status: SyncStatus.failed,
        attempts: attempts,
        lastError: e.toString(),
        nextRetryAt: now().add(backoff(attempts)),
      ));
    }
    onChanged?.call();
  }

  /// Wake up when the earliest failed visit becomes due.
  Future<void> _scheduleNext() async {
    _timer?.cancel();
    final list = await repo.unsynced();
    final times = list.map((v) => v.nextRetryAt).whereType<DateTime>().toList()
      ..sort();
    if (times.isEmpty) return;
    var wait = times.first.difference(now());
    if (wait < const Duration(milliseconds: 200)) {
      wait = const Duration(milliseconds: 200);
    }
    _timer = Timer(wait, () => syncNow());
  }

  Future<void> recoverOnStartup() => repo.resetStaleSyncing();

  void dispose() => _timer?.cancel();
}

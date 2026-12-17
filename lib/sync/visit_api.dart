import 'dart:math';

import '../models/visit.dart';

abstract class VisitApi {
  /// Throws on failure. Must be idempotent on [Visit.id].
  Future<void> send(Visit visit);
}

/// Fake endpoint: random latency and failures, dedupes by id.
class FakeVisitApi implements VisitApi {
  final double failureRate;
  final Duration latency;
  final _rng = Random();
  final Set<String> received = {};

  FakeVisitApi({this.failureRate = 0.5, this.latency = const Duration(milliseconds: 600)});

  @override
  Future<void> send(Visit visit) async {
    await Future<void>.delayed(latency);
    if (_rng.nextDouble() < failureRate) {
      throw Exception('No signal (simulated)');
    }
    received.add(visit.id); // idempotent
  }
}

enum Outcome {
  sale('Sale'),
  followUp('Follow-up'),
  notInterested('Not interested'),
  closed('Shop closed');

  final String label;
  const Outcome(this.label);

  static Outcome fromName(String n) =>
      Outcome.values.firstWhere((o) => o.name == n, orElse: () => Outcome.followUp);
}

enum SyncStatus { pending, syncing, synced, failed }

class Visit {
  final String id;
  final String shopName;
  final Outcome outcome;
  final String note;
  final String? photoPath;
  final DateTime createdAt;
  final SyncStatus status;
  final int attempts;
  final String? lastError;
  final DateTime? nextRetryAt;

  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.photoPath,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.nextRetryAt,
  });

  Visit copyWith({
    SyncStatus? status,
    int? attempts,
    String? lastError,
    DateTime? nextRetryAt,
    bool clearError = false,
    bool clearRetry = false,
  }) =>
      Visit(
        id: id,
        shopName: shopName,
        outcome: outcome,
        note: note,
        photoPath: photoPath,
        createdAt: createdAt,
        status: status ?? this.status,
        attempts: attempts ?? this.attempts,
        lastError: clearError ? null : (lastError ?? this.lastError),
        nextRetryAt: clearRetry ? null : (nextRetryAt ?? this.nextRetryAt),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'shop_name': shopName,
        'outcome': outcome.name,
        'note': note,
        'photo_path': photoPath,
        'created_at': createdAt.millisecondsSinceEpoch,
        'status': status.name,
        'attempts': attempts,
        'last_error': lastError,
        'next_retry_at': nextRetryAt?.millisecondsSinceEpoch,
      };

  factory Visit.fromMap(Map<String, Object?> m) => Visit(
        id: m['id'] as String,
        shopName: m['shop_name'] as String,
        outcome: Outcome.fromName(m['outcome'] as String),
        note: (m['note'] as String?) ?? '',
        photoPath: m['photo_path'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        status: SyncStatus.values.firstWhere((s) => s.name == m['status']),
        attempts: m['attempts'] as int,
        lastError: m['last_error'] as String?,
        nextRetryAt: m['next_retry_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['next_retry_at'] as int),
      );

  /// Payload sent to the server (no local-only fields).
  Map<String, Object?> toJson() => {
        'id': id,
        'shopName': shopName,
        'outcome': outcome.name,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'hasPhoto': photoPath != null,
      };
}

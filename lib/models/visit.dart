enum SyncStatus { pending, synced }

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.notes,
    required this.createdAt,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.nextAttemptAt,
  });

  final String id;
  final String shopName;
  final String outcome;
  final String notes;
  final DateTime createdAt;
  final SyncStatus status;
  final int attempts;
  final DateTime? nextAttemptAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome,
    'notes': notes,
    'created_at': createdAt.millisecondsSinceEpoch,
    'status': status.name,
    'attempts': attempts,
    'next_attempt_at': nextAttemptAt?.millisecondsSinceEpoch,
  };

  factory Visit.fromMap(Map<String, Object?> map) => Visit(
    id: map['id'] as String,
    shopName: map['shop_name'] as String,
    outcome: map['outcome'] as String,
    notes: map['notes'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    status: SyncStatus.values.byName(map['status'] as String),
    attempts: map['attempts'] as int,
    nextAttemptAt: map['next_attempt_at'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(map['next_attempt_at'] as int),
  );
}

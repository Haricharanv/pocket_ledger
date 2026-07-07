/// Represents a single expense entry.
class Expense {
  final String id;
  final double amount;
  final String category;
  final DateTime date;
  final String note;
  final DateTime createdAt;
  /// Where this expense originated: 'manual' or 'sms'.
  final String source;

  Expense({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
    DateTime? createdAt,
    this.source = 'manual',
  }) : createdAt = createdAt ?? DateTime.now();

  /// Create a copy with modified fields.
  Expense copyWith({
    String? id,
    double? amount,
    String? category,
    DateTime? date,
    String? note,
    String? source,
  }) {
    return Expense(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      note: note ?? this.note,
      createdAt: createdAt,
      source: source ?? this.source,
    );
  }

  /// Serialize to JSON map for storage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'note': note,
      'createdAt': createdAt.toIso8601String(),
      'source': source,
    };
  }

  /// Deserialize from JSON map.
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      source: json['source'] as String? ?? 'manual',
    );
  }
}


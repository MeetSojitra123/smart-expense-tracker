// lib/models/expense_model.dart
// Expense data model with Hive support and JSON serialization

import 'package:hive/hive.dart';

part 'expense_model.g.dart';

/// Hive TypeAdapter annotation — typeId must be unique across all Hive models
@HiveType(typeId: 0)
class ExpenseModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId; // Firebase UID — isolates data per user

  @HiveField(2)
  double amount;

  @HiveField(3)
  String category; // Category ID (e.g., 'food', 'travel')

  @HiveField(4)
  DateTime date;

  @HiveField(5)
  String notes;

  @HiveField(6)
  bool isSynced; // false = pending Firestore upload

  @HiveField(7)
  DateTime createdAt;

  ExpenseModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.date,
    this.notes = '',
    this.isSynced = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Convert to Firestore-compatible map
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create from Firestore document
  factory ExpenseModel.fromFirestore(Map<String, dynamic> data) {
    return ExpenseModel(
      id: data['id'] as String,
      userId: data['userId'] as String,
      amount: (data['amount'] as num).toDouble(),
      category: data['category'] as String,
      date: DateTime.parse(data['date'] as String),
      notes: data['notes'] as String? ?? '',
      isSynced: true,
      createdAt: DateTime.parse(data['createdAt'] as String),
    );
  }

  /// Create a copy with updated fields
  ExpenseModel copyWith({
    String? id,
    String? userId,
    double? amount,
    String? category,
    DateTime? date,
    String? notes,
    bool? isSynced,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt,
    );
  }

  @override
  String toString() =>
      'ExpenseModel($id, $category, $amount, ${date.toIso8601String()})';
}

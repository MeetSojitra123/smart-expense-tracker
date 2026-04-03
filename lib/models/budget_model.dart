// lib/models/budget_model.dart
// Budget data model with per-category budgets and Hive support

import 'package:hive/hive.dart';

part 'budget_model.g.dart';

/// Stores the monthly budget — one document per user per month-year
@HiveType(typeId: 1)
class BudgetModel extends HiveObject {
  @HiveField(0)
  String userId;

  @HiveField(1)
  String monthYear; // e.g., "2026-04"

  @HiveField(2)
  double totalBudget; // Overall monthly budget

  @HiveField(3)
  Map<String, double> categoryBudgets; // e.g., {"food": 5000, "travel": 2000}

  @HiveField(4)
  DateTime updatedAt;

  BudgetModel({
    required this.userId,
    required this.monthYear,
    required this.totalBudget,
    Map<String, double>? categoryBudgets,
    DateTime? updatedAt,
  })  : categoryBudgets = categoryBudgets ?? {},
        updatedAt = updatedAt ?? DateTime.now();

  /// Unique key per user per month
  String get hiveKey => '${userId}_$monthYear';

  /// Convert to Firestore-compatible map
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'monthYear': monthYear,
      'totalBudget': totalBudget,
      'categoryBudgets': categoryBudgets,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create from Firestore document
  factory BudgetModel.fromFirestore(Map<String, dynamic> data) {
    final catMap = <String, double>{};
    final raw = data['categoryBudgets'] as Map<String, dynamic>? ?? {};
    raw.forEach((k, v) => catMap[k] = (v as num).toDouble());

    return BudgetModel(
      userId: data['userId'] as String,
      monthYear: data['monthYear'] as String,
      totalBudget: (data['totalBudget'] as num).toDouble(),
      categoryBudgets: catMap,
      updatedAt: DateTime.parse(data['updatedAt'] as String),
    );
  }

  /// Create a copy with updated fields
  BudgetModel copyWith({
    double? totalBudget,
    Map<String, double>? categoryBudgets,
  }) {
    return BudgetModel(
      userId: userId,
      monthYear: monthYear,
      totalBudget: totalBudget ?? this.totalBudget,
      categoryBudgets: categoryBudgets ?? Map.from(this.categoryBudgets),
      updatedAt: DateTime.now(),
    );
  }
}

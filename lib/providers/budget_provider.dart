// lib/providers/budget_provider.dart
// Budget state management — tracks spending vs budget and triggers alerts

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/budget_model.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/helpers.dart';
import 'auth_provider.dart';
import 'expense_provider.dart';

class BudgetNotifier extends StateNotifier<BudgetModel?> {
  final String userId;
  final FirestoreService _firestoreService;

  BudgetNotifier(this.userId, this._firestoreService) : super(null) {
    _loadBudget();
  }

  String get _currentMonthYear =>
      AppHelpers.getMonthYearKey(DateTime.now());

  void _loadBudget() {
    final budget = DatabaseService.getBudget(userId, _currentMonthYear);
    state = budget;

    // Watch Hive for budget changes
    DatabaseService.watchBudgets().listen((_) {
      state = DatabaseService.getBudget(userId, _currentMonthYear);
    });
  }

  /// Save/update the monthly budget (locally + Firestore)
  Future<void> saveBudget({
    required double totalBudget,
    Map<String, double>? categoryBudgets,
  }) async {
    final budget = BudgetModel(
      userId: userId,
      monthYear: _currentMonthYear,
      totalBudget: totalBudget,
      categoryBudgets: categoryBudgets ?? state?.categoryBudgets ?? {},
    );
    await DatabaseService.saveBudget(budget);
    state = budget;

    // Sync to Firestore if online
    final online = await _firestoreService.isOnline();
    if (online) {
      try {
        await _firestoreService.saveBudget(userId, budget);
      } catch (e) {
        // Silently fail cloud sync, budget is safely stored locally
      }
    }
  }

  /// Check if notifications should be sent based on spending
  Future<void> checkBudgetAlerts(double totalSpent) async {
    if (state == null || state!.totalBudget <= 0) return;
    await NotificationService.instance.checkAndNotify(
      totalSpent: totalSpent,
      totalBudget: state!.totalBudget,
    );
  }
}

final budgetProvider =
    StateNotifierProvider<BudgetNotifier, BudgetModel?>((ref) {
  final userId = ref.watch(currentUserIdProvider) ?? 'guest';
  return BudgetNotifier(userId, ref.read(firestoreServiceProvider));
});

/// Derived provider — total spending this month from expenses
final monthlySpendingProvider = Provider<double>((ref) {
  final expenseState = ref.watch(expenseProvider);
  final monthRange = AppHelpers.getCurrentMonthRange();
  return expenseState.expenses
      .where((e) =>
          !e.date.isBefore(monthRange.start) &&
          !e.date.isAfter(monthRange.end))
      .fold(0.0, (sum, e) => sum + e.amount);
});

/// Remaining budget this month (can be negative if exceeded)
final remainingBudgetProvider = Provider<double>((ref) {
  final budget = ref.watch(budgetProvider);
  final spent = ref.watch(monthlySpendingProvider);
  if (budget == null) return 0.0;
  return budget.totalBudget - spent;
});

/// Progress ratio 0.0 → 1.0+ (can exceed 1.0 when over budget)
final budgetProgressProvider = Provider<double>((ref) {
  final budget = ref.watch(budgetProvider);
  final spent = ref.watch(monthlySpendingProvider);
  if (budget == null || budget.totalBudget <= 0) return 0.0;
  return (spent / budget.totalBudget).clamp(0.0, 1.5);
});

// lib/providers/expense_provider.dart
// Riverpod providers for expense management with search, filter, and CRUD

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/expense_model.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';
import 'auth_provider.dart';


// ── View filter enum ─────────────────────────────────────────────────────── //

enum ExpenseViewFilter { today, week, month, all }

// ── Expense list state ───────────────────────────────────────────────────── //

class ExpenseState {
  final List<ExpenseModel> expenses;
  final String searchQuery;
  final String? categoryFilter;
  final ExpenseViewFilter viewFilter;

  const ExpenseState({
    this.expenses = const [],
    this.searchQuery = '',
    this.categoryFilter,
    this.viewFilter = ExpenseViewFilter.month,
  });

  ExpenseState copyWith({
    List<ExpenseModel>? expenses,
    String? searchQuery,
    String? categoryFilter,
    ExpenseViewFilter? viewFilter,
    bool clearCategory = false,
  }) {
    return ExpenseState(
      expenses: expenses ?? this.expenses,
      searchQuery: searchQuery ?? this.searchQuery,
      categoryFilter: clearCategory ? null : (categoryFilter ?? this.categoryFilter),
      viewFilter: viewFilter ?? this.viewFilter,
    );
  }

  /// Apply search + category + date filter to produce visible expenses
  List<ExpenseModel> get filtered {
    var result = List<ExpenseModel>.from(expenses);

    // Date range filter
    if (viewFilter != ExpenseViewFilter.all) {
      DateTimeRange? range;
      if (viewFilter == ExpenseViewFilter.today) {
        range = AppHelpers.getTodayRange();
      } else if (viewFilter == ExpenseViewFilter.week) {
        range = AppHelpers.getCurrentWeekRange();
      } else if (viewFilter == ExpenseViewFilter.month) {
        range = AppHelpers.getCurrentMonthRange();
      }
      if (range != null) {
        result = result.where((e) =>
            !e.date.isBefore(range!.start) && !e.date.isAfter(range.end)).toList();
      }
    }

    // Category filter
    if (categoryFilter != null) {
      result = result.where((e) => e.category == categoryFilter).toList();
    }

    // Search filter
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      result = result.where((e) =>
          e.notes.toLowerCase().contains(query) ||
          e.category.toLowerCase().contains(query) ||
          e.amount.toString().contains(query)).toList();
    }

    return result;
  }

  /// Total amount of filtered expenses
  double get filteredTotal =>
      filtered.fold(0, (sum, e) => sum + e.amount);
}

// ── Expense notifier ─────────────────────────────────────────────────────── //

class ExpenseNotifier extends StateNotifier<ExpenseState> {
  final String userId;
  final FirestoreService _firestoreService;

  ExpenseNotifier(this.userId, this._firestoreService)
      : super(const ExpenseState()) {
    _loadExpenses();
  }

  void _loadExpenses() {
    final expenses = DatabaseService.getExpensesByUser(userId);
    state = state.copyWith(expenses: expenses);

    // Watch for Hive changes and reload
    DatabaseService.watchExpenses().listen((_) {
      final updated = DatabaseService.getExpensesByUser(userId);
      state = state.copyWith(expenses: updated);
    });
  }

  // ── CRUD ─────────────────────────────────────────────────────────────────── //

  Future<void> addExpense(ExpenseModel expense) async {
    await DatabaseService.saveExpense(expense);
    // Try to sync immediately if online
    final online = await _firestoreService.isOnline();
    if (online) {
      try {
        await _firestoreService.syncExpenses(userId);
      } catch (e) {
        // Silently fail cloud sync
      }
    }
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    await DatabaseService.updateExpense(expense);
    final online = await _firestoreService.isOnline();
    if (online) {
      try {
        await _firestoreService.syncExpenses(userId);
      } catch (e) {
        // Silently fail cloud sync
      }
    }
  }

  Future<void> deleteExpense(ExpenseModel expense) async {
    await DatabaseService.deleteExpense(expense.id);
    // Also delete from Firestore if was synced
    if (expense.isSynced) {
      final online = await _firestoreService.isOnline();
      if (online) {
        try {
          await _firestoreService.deleteExpense(userId, expense.id);
        } catch (e) {
          // Silently fail cloud sync
        }
      }
    }
  }

  // ── Filtering ─────────────────────────────────────────────────────────────── //

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategoryFilter(String? category) {
    if (category == state.categoryFilter) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(categoryFilter: category);
    }
  }

  void setViewFilter(ExpenseViewFilter filter) {
    state = state.copyWith(viewFilter: filter);
  }

  // ── Analytics helpers ────────────────────────────────────────────────────── //

  /// Spending insights text for dashboard
  List<String> getInsights() {
    final insights = <String>[];
    final monthRange = AppHelpers.getCurrentMonthRange();
    final prevMonthStart = DateTime(monthRange.start.year, monthRange.start.month - 1, 1);
    final prevMonthEnd = DateTime(monthRange.start.year, monthRange.start.month, 0);

    final currentMonthExpenses = state.expenses.where((e) =>
        !e.date.isBefore(monthRange.start) && !e.date.isAfter(monthRange.end));
    final prevMonthExpenses = state.expenses.where((e) =>
        !e.date.isBefore(prevMonthStart) && !e.date.isAfter(prevMonthEnd));

    // Category-wise comparison
    final currentTotals = <String, double>{};
    for (final e in currentMonthExpenses) {
      currentTotals[e.category] = (currentTotals[e.category] ?? 0) + e.amount;
    }
    final prevTotals = <String, double>{};
    for (final e in prevMonthExpenses) {
      prevTotals[e.category] = (prevTotals[e.category] ?? 0) + e.amount;
    }

    for (final catId in currentTotals.keys) {
      final current = currentTotals[catId] ?? 0;
      final prev = prevTotals[catId] ?? 0;
      if (prev > 0) {
        final change = ((current - prev) / prev * 100).round();
        if (change > 20) {
          insights.add(
              '📈 You spent ${change}% more on ${_catName(catId)} this month vs last month.');
        } else if (change < -20) {
          insights.add(
              '📉 Great! You spent ${change.abs()}% less on ${_catName(catId)} this month.');
        }
      } else if (current > 0) {
        insights.add('🆕 New spending on ${_catName(catId)} this month.');
      }
    }

    if (insights.isEmpty) {
      insights.add('💡 Add more expenses to see spending insights!');
    }
    return insights.take(3).toList();
  }

  String _catName(String id) {
    const names = {
      'food': 'Food',
      'travel': 'Travel',
      'bills': 'Bills',
      'shopping': 'Shopping',
      'health': 'Health',
      'entertainment': 'Entertainment',
      'education': 'Education',
      'subscriptions': 'Subscriptions',
      'groceries': 'Groceries',
    };
    return names[id] ?? id;
  }
}

// ── Provider ─────────────────────────────────────────────────────────────── //

final expenseProvider =
    StateNotifierProvider<ExpenseNotifier, ExpenseState>((ref) {
  final userId = ref.watch(currentUserIdProvider) ?? 'guest';
  return ExpenseNotifier(userId, ref.read(firestoreServiceProvider));
});

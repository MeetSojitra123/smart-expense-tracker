// lib/services/database_service.dart
// Offline-first local database using Hive
// Handles all CRUD for expenses and budgets locally

import 'package:hive_flutter/hive_flutter.dart';
import '../models/expense_model.dart';
import '../models/budget_model.dart';
import '../utils/constants.dart';

class DatabaseService {
  // Lazy boxes — opened only when first accessed
  static Box<ExpenseModel> get _expenseBox =>
      Hive.box<ExpenseModel>(AppConstants.hiveExpenseBox);

  static Box<BudgetModel> get _budgetBox =>
      Hive.box<BudgetModel>(AppConstants.hiveBudgetBox);

  static Box get _settingsBox =>
      Hive.box(AppConstants.hiveSettingsBox);

  // ── Initialization ──────────────────────────────────────────────────────── //

  /// Open all Hive boxes — call once at app startup in main()
  static Future<void> initialize() async {
    await Hive.initFlutter();

    // Register adapters (only if not already registered)
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ExpenseModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(BudgetModelAdapter());
    }

    // Open boxes
    await Hive.openBox<ExpenseModel>(AppConstants.hiveExpenseBox);
    await Hive.openBox<BudgetModel>(AppConstants.hiveBudgetBox);
    await Hive.openBox(AppConstants.hiveSettingsBox);
  }

  // ── Expense CRUD ─────────────────────────────────────────────────────────── //

  /// Save a new expense (uses expense ID as Hive key)
  static Future<void> saveExpense(ExpenseModel expense) async {
    await _expenseBox.put(expense.id, expense);
  }

  /// Update an existing expense
  static Future<void> updateExpense(ExpenseModel expense) async {
    expense.isSynced = false; // mark for re-sync
    await _expenseBox.put(expense.id, expense);
  }

  /// Delete an expense by ID
  static Future<void> deleteExpense(String id) async {
    await _expenseBox.delete(id);
  }

  /// Get all expenses for a specific user, sorted newest first
  static List<ExpenseModel> getExpensesByUser(String userId) {
    final all = _expenseBox.values
        .where((e) => e.userId == userId)
        .toList();
    all.sort((a, b) => b.date.compareTo(a.date));
    return all;
  }

  /// Get expenses for a user filtered by date range
  static List<ExpenseModel> getExpensesInRange(
    String userId,
    DateTime start,
    DateTime end,
  ) {
    return _expenseBox.values
        .where((e) =>
            e.userId == userId &&
            !e.date.isBefore(start) &&
            !e.date.isAfter(end))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Get all expenses not yet synced to Firestore
  static List<ExpenseModel> getUnsyncedExpenses(String userId) {
    return _expenseBox.values
        .where((e) => e.userId == userId && !e.isSynced)
        .toList();
  }

  /// Mark a list of expenses as synced
  static Future<void> markAsSynced(List<String> ids) async {
    for (final id in ids) {
      final expense = _expenseBox.get(id);
      if (expense != null) {
        expense.isSynced = true;
        await expense.save();
      }
    }
  }

  /// Get a stream of changes to the expense box (for reactive UI)
  static Stream<BoxEvent> watchExpenses() => _expenseBox.watch();

  /// Get category-wise spending totals for a user in a given month
  static Map<String, double> getCategoryTotals(
    String userId,
    String monthYear, // e.g., "2026-04"
  ) {
    final expenses = _expenseBox.values.where((e) {
      final key =
          '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}';
      return e.userId == userId && key == monthYear;
    });

    final totals = <String, double>{};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  /// Get total spending for a user in the current month
  static double getMonthlyTotal(String userId, String monthYear) {
    return getCategoryTotals(userId, monthYear)
        .values
        .fold(0, (sum, v) => sum + v);
  }

  /// Get monthly totals for the past N months (for bar chart)
  static Map<String, double> getMonthlyTrends(String userId, int months) {
    final now = DateTime.now();
    final result = <String, double>{};
    for (int i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final key =
          '${month.year}-${month.month.toString().padLeft(2, '0')}';
      result[key] = getMonthlyTotal(userId, key);
    }
    return result;
  }

  // ── Budget CRUD ──────────────────────────────────────────────────────────── //

  /// Save or update a monthly budget
  static Future<void> saveBudget(BudgetModel budget) async {
    await _budgetBox.put(budget.hiveKey, budget);
  }

  /// Get the budget for a specific user and month
  static BudgetModel? getBudget(String userId, String monthYear) {
    return _budgetBox.get('${userId}_$monthYear');
  }

  /// Watch for budget changes
  static Stream<BoxEvent> watchBudgets() => _budgetBox.watch();

  // ── Settings ─────────────────────────────────────────────────────────────── //

  static bool getDarkMode() =>
      _settingsBox.get(AppConstants.hiveThemeKey, defaultValue: false) as bool;

  static Future<void> setDarkMode(bool value) =>
      _settingsBox.put(AppConstants.hiveThemeKey, value);

  // ── Cleanup ──────────────────────────────────────────────────────────────── //

  /// Delete all local data for a user (on logout/account delete)
  static Future<void> clearUserData(String userId) async {
    final expenseKeys = _expenseBox.values
        .where((e) => e.userId == userId)
        .map((e) => e.id)
        .toList();
    await _expenseBox.deleteAll(expenseKeys);

    final budgetKeys = _budgetBox.values
        .where((b) => b.userId == userId)
        .map((b) => b.hiveKey)
        .toList();
    await _budgetBox.deleteAll(budgetKeys);
  }
}

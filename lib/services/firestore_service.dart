// lib/services/firestore_service.dart
// Cloud sync service — uploads local Hive data to Firestore
// Auto-syncs when internet is available via connectivity_plus

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/expense_model.dart';
import '../models/budget_model.dart';
import 'database_service.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection references ─────────────────────────────────────────────────── //

  CollectionReference<Map<String, dynamic>> _expensesCol(String userId) =>
      _db.collection('users').doc(userId).collection('expenses');

  DocumentReference<Map<String, dynamic>> _budgetDoc(
          String userId, String monthYear) =>
      _db
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .doc(monthYear);

  // ── Expense sync ─────────────────────────────────────────────────────────── //

  /// Upload all unsynced local expenses to Firestore
  Future<void> syncExpenses(String userId) async {
    final unsynced = DatabaseService.getUnsyncedExpenses(userId);
    if (unsynced.isEmpty) return;

    final batch = _db.batch();
    for (final expense in unsynced) {
      final ref = _expensesCol(userId).doc(expense.id);
      batch.set(ref, expense.toFirestore(), SetOptions(merge: true));
    }
    await batch.commit();

    // Mark as synced locally
    await DatabaseService.markAsSynced(unsynced.map((e) => e.id).toList());
  }

  /// Delete an expense from Firestore
  Future<void> deleteExpense(String userId, String expenseId) async {
    await _expensesCol(userId).doc(expenseId).delete();
  }

  /// Fetch all expenses from Firestore and merge into local Hive
  Future<void> fetchAndMergeExpenses(String userId) async {
    final snapshot = await _expensesCol(userId).get();
    for (final doc in snapshot.docs) {
      final expense = ExpenseModel.fromFirestore(doc.data());
      // Only overwrite if not already locally present or newer
      final local = DatabaseService.getExpensesByUser(userId)
          .where((e) => e.id == expense.id)
          .firstOrNull;
      if (local == null) {
        await DatabaseService.saveExpense(expense);
      }
    }
  }

  // ── Budget sync ──────────────────────────────────────────────────────────── //

  /// Save budget to Firestore
  Future<void> saveBudget(String userId, BudgetModel budget) async {
    await _budgetDoc(userId, budget.monthYear)
        .set(budget.toFirestore(), SetOptions(merge: true));
  }

  /// Fetch budget from Firestore
  Future<BudgetModel?> fetchBudget(String userId, String monthYear) async {
    final doc = await _budgetDoc(userId, monthYear).get();
    if (!doc.exists || doc.data() == null) return null;
    return BudgetModel.fromFirestore(doc.data()!);
  }

  // ── Auto-sync on connectivity ─────────────────────────────────────────────── //

  /// Listen for connectivity and trigger sync when online
  void listenAndAutoSync(String userId) {
    Connectivity().onConnectivityChanged.listen((results) async {
      // In v6, onConnectivityChanged emits List<ConnectivityResult>
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      if (isOnline) {
        try {
          await syncExpenses(userId);
        } catch (_) {
          // Silently fail — will retry next time online
        }
      }
    });
  }

  /// Check current connectivity
  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    // In v6, checkConnectivity returns List<ConnectivityResult>
    return results.any((r) => r != ConnectivityResult.none);
  }
}

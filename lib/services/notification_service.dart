// lib/services/notification_service.dart
// Local push notifications using flutter_local_notifications
// Fires alerts when budget reaches 80% or is exceeded

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../utils/constants.dart';

class NotificationService {
  // Singleton
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ── Initialization ──────────────────────────────────────────────────────── //

  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    // Navigation on notification tap can be handled here via a global navigator key
  }

  // ── Notification channel ─────────────────────────────────────────────────── //

  AndroidNotificationDetails get _androidDetails =>
      const AndroidNotificationDetails(
        'fintrack_budget_channel', // channel ID
        'Budget Alerts', // channel name
        channelDescription: 'Alerts when you reach or exceed your budget',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      );

  // ── Budget alert notifications ───────────────────────────────────────────── //

  /// Show a warning when 80% of budget is consumed
  Future<void> showBudgetWarning({
    required String spent,
    required String budget,
  }) async {
    await _plugin.show(
      AppConstants.notificationId80,
      '⚠️ Budget Alert — FinTrack',
      'You\'ve used 80% of your budget! Spent $spent of $budget.',
      NotificationDetails(android: _androidDetails),
    );
  }

  /// Show an alert when budget is fully exceeded
  Future<void> showBudgetExceeded({
    required String spent,
    required String budget,
  }) async {
    await _plugin.show(
      AppConstants.notificationId100,
      '🚨 Budget Exceeded — FinTrack',
      'You\'ve exceeded your monthly budget! Spent $spent (limit: $budget).',
      NotificationDetails(android: _androidDetails),
    );
  }

  /// Check budget thresholds and fire appropriate notification
  Future<void> checkAndNotify({
    required double totalSpent,
    required double totalBudget,
  }) async {
    if (totalBudget <= 0) return;

    final ratio = totalSpent / totalBudget;
    final spentStr = '₹${totalSpent.toStringAsFixed(0)}';
    final budgetStr = '₹${totalBudget.toStringAsFixed(0)}';

    if (ratio >= AppConstants.budgetExceededThreshold) {
      await showBudgetExceeded(spent: spentStr, budget: budgetStr);
    } else if (ratio >= AppConstants.budgetWarningThreshold) {
      await showBudgetWarning(spent: spentStr, budget: budgetStr);
    }
  }

  /// Request notification permissions on Android 13+
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Cancel all pending notifications
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

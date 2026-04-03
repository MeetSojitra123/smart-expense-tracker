// lib/utils/helpers.dart
// Utility helper functions for formatting dates, currency, and calculations

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:intl/intl.dart';

class AppHelpers {
  /// Format amount as Indian rupee (e.g., ₹1,234.56)
  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  /// Format date as "Mon, 3 Apr 2026"
  static String formatDate(DateTime date) {
    return DateFormat('EEE, d MMM yyyy').format(date);
  }

  /// Format date as "Apr 2026" for month-year display
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMM yyyy').format(date);
  }

  /// Format date as "dd/MM/yyyy" for CSV export
  static String formatDateForCsv(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Get month-year key string (e.g., "2026-04") for budget grouping
  static String getMonthYearKey(DateTime date) {
    return DateFormat('yyyy-MM').format(date);
  }

  /// Get the start and end of the current week
  static DateTimeRange getCurrentWeekRange() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return DateTimeRange(
      start: DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      end: DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day, 23, 59, 59),
    );
  }

  /// Get the start and end of the current month
  static DateTimeRange getCurrentMonthRange() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return DateTimeRange(start: startOfMonth, end: endOfMonth);
  }

  /// Get start and end of today
  static DateTimeRange getTodayRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day),
      end: DateTime(now.year, now.month, now.day, 23, 59, 59),
    );
  }

  /// Calculate percentage (safe division)
  static double calculatePercentage(double spent, double budget) {
    if (budget <= 0) return 0.0;
    return (spent / budget).clamp(0.0, 2.0); // allow >100% to show overspend
  }

  /// Get greeting based on time of day
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  /// Format large numbers compactly (e.g., 12500 → ₹12.5K)
  static String formatCompact(double amount) {
    if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(1)}K';
    }
    return '₹${amount.toStringAsFixed(0)}';
  }
}

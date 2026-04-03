// lib/utils/constants.dart
// App-wide constants: categories, expense types, colors

import 'package:flutter/material.dart';

/// Expense categories with display name, icon, and color
class ExpenseCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

/// All supported expense categories
const List<ExpenseCategory> kCategories = [
  ExpenseCategory(
    id: 'food',
    name: 'Food & Dining',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFFF6B6B),
  ),
  ExpenseCategory(
    id: 'travel',
    name: 'Travel',
    icon: Icons.directions_car_rounded,
    color: Color(0xFF4ECDC4),
  ),
  ExpenseCategory(
    id: 'bills',
    name: 'Bills & Utilities',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFFFE66D),
  ),
  ExpenseCategory(
    id: 'shopping',
    name: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFFA29BFE),
  ),
  ExpenseCategory(
    id: 'health',
    name: 'Health',
    icon: Icons.favorite_rounded,
    color: Color(0xFFFF7675),
  ),
  ExpenseCategory(
    id: 'entertainment',
    name: 'Entertainment',
    icon: Icons.movie_rounded,
    color: Color(0xFFFD79A8),
  ),
  ExpenseCategory(
    id: 'education',
    name: 'Education',
    icon: Icons.school_rounded,
    color: Color(0xFF6C5CE7),
  ),
  ExpenseCategory(
    id: 'subscriptions',
    name: 'Subscriptions',
    icon: Icons.subscriptions_rounded,
    color: Color(0xFF00B894),
  ),
  ExpenseCategory(
    id: 'groceries',
    name: 'Groceries',
    icon: Icons.local_grocery_store_rounded,
    color: Color(0xFF55EFC4),
  ),
  ExpenseCategory(
    id: 'other',
    name: 'Other',
    icon: Icons.category_rounded,
    color: Color(0xFFB2BEC3),
  ),
];

/// Get a category by its id (returns 'other' if not found)
ExpenseCategory getCategoryById(String id) {
  return kCategories.firstWhere(
    (c) => c.id == id,
    orElse: () => kCategories.last,
  );
}

/// App-wide string constants
class AppConstants {
  static const String appName = 'FinTrack';
  static const String currencySymbol = '₹';
  static const String hiveExpenseBox = 'expenses';
  static const String hiveBudgetBox = 'budgets';
  static const String hiveSettingsBox = 'settings';
  static const String hiveThemeKey = 'isDarkMode';

  // Notification IDs
  static const int notificationId80 = 1001;
  static const int notificationId100 = 1002;

  // Budget alert thresholds
  static const double budgetWarningThreshold = 0.80; // 80%
  static const double budgetExceededThreshold = 1.0; // 100%
}

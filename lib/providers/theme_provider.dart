// lib/providers/theme_provider.dart
// Riverpod provider for dark/light mode toggle, persisted via Hive

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database_service.dart';

class ThemeNotifier extends StateNotifier<bool> {
  // state = true means dark mode
  ThemeNotifier() : super(DatabaseService.getDarkMode());

  void toggleTheme() {
    state = !state;
    DatabaseService.setDarkMode(state);
  }

  void setDarkMode(bool value) {
    state = value;
    DatabaseService.setDarkMode(value);
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier();
});

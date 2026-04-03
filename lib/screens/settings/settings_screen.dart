// lib/screens/settings/settings_screen.dart
// App settings: dark mode, CSV export, account info, logout

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/export_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider);
    final authState = ref.watch(authStateProvider);
    final theme = Theme.of(context);

    final user = authState.whenOrNull(data: (u) => u);
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          // Profile section
          if (user != null) ...[
            const SizedBox(height: 16),
            _buildSectionHeader('Account', theme),
            _buildCard(
              theme,
              isDark,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    (user.displayName?.isNotEmpty == true
                            ? user.displayName![0]
                            : user.email?[0] ?? 'U')
                        .toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text(
                  user.displayName ?? 'FinTrack User',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                ),
                subtitle: Text(
                  user.email ?? '',
                  style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                      fontFamily: 'Poppins',
                      fontSize: 12),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Premium',
                    style: TextStyle(
                        color: theme.colorScheme.secondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Poppins'),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          _buildSectionHeader('Preferences', theme),
          _buildCard(
            theme,
            isDark,
            child: Column(
              children: [
                // Dark mode toggle
                SwitchListTile(
                  value: isDark,
                  onChanged: (_) =>
                      ref.read(themeProvider.notifier).toggleTheme(),
                  secondary: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C5CE7).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.dark_mode_rounded,
                        color: Color(0xFF6C5CE7), size: 18),
                  ),
                  title: const Text('Dark Mode',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    isDark ? 'Currently dark' : 'Currently light',
                    style: TextStyle(
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.45),
                        fontFamily: 'Poppins',
                        fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _buildSectionHeader('Data', theme),
          _buildCard(
            theme,
            isDark,
            child: Column(
              children: [
                // Export CSV
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF00B894).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.download_rounded,
                        color: Color(0xFF00B894), size: 18),
                  ),
                  title: const Text('Export to CSV',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    'Download all your expenses',
                    style: TextStyle(
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.45),
                        fontFamily: 'Poppins',
                        fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    if (userId == null) return;
                    final expenses =
                        ref.read(expenseProvider).expenses;
                    if (expenses.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('No expenses to export')),
                      );
                      return;
                    }
                    await ExportService.exportToCSV(expenses);
                  },
                ),
                const Divider(height: 1, indent: 52),

                // Cloud sync status
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ECDC4).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.cloud_sync_rounded,
                        color: Color(0xFF4ECDC4), size: 18),
                  ),
                  title: const Text('Cloud Sync',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    'Auto-syncs when online via Firebase',
                    style: TextStyle(
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.45),
                        fontFamily: 'Poppins',
                        fontSize: 12),
                  ),
                  trailing: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00B894),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _buildSectionHeader('About', theme),
          _buildCard(
            theme,
            isDark,
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Version',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                  trailing: Text('1.0.0',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
                ),
                const Divider(height: 1, indent: 52),
                const ListTile(
                  leading: Icon(Icons.business_rounded),
                  title: Text('Developer',
                      style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w500)),
                  trailing: Text('FinTrack Inc.',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Logout button
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Sign Out'),
                      content:
                          const Text('Are you sure you want to sign out?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel')),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.red),
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && userId != null) {
                    await ref
                        .read(authNotifierProvider.notifier)
                        .signOut(userId);
                  }
                },
                icon: const Icon(Icons.logout_rounded, color: Colors.red),
                label: const Text('Sign Out',
                    style: TextStyle(color: Colors.red, fontFamily: 'Poppins')),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: theme.colorScheme.onSurface.withOpacity(0.4),
          fontFamily: 'Poppins',
        ),
      ),
    );
  }

  Widget _buildCard(ThemeData theme, bool isDark,
      {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16213E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
    );
  }
}

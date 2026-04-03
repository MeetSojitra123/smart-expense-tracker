// lib/screens/budget/budget_screen.dart
// Monthly budget setting screen — overall + per-category budgets

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/budget_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/budget_progress_card.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  final _budgetController = TextEditingController();
  final Map<String, TextEditingController> _catControllers = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize controllers for each category
    for (final cat in kCategories) {
      _catControllers[cat.id] = TextEditingController();
    }
    _prefill();
  }

  void _prefill() {
    final budget = ref.read(budgetProvider);
    if (budget != null) {
      _budgetController.text = budget.totalBudget.toStringAsFixed(0);
      for (final cat in kCategories) {
        final catBudget = budget.categoryBudgets[cat.id] ?? 0;
        if (catBudget > 0) {
          _catControllers[cat.id]!.text = catBudget.toStringAsFixed(0);
        }
      }
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    for (final c in _catControllers.values) c.dispose();
    super.dispose();
  }

  Future<void> _saveBudget() async {
    final totalStr = _budgetController.text.trim();
    if (totalStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your monthly budget')),
      );
      return;
    }

    final total = double.tryParse(totalStr);
    if (total == null || total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid budget amount')),
      );
      return;
    }

    final catBudgets = <String, double>{};
    for (final cat in kCategories) {
      final val = double.tryParse(_catControllers[cat.id]!.text);
      if (val != null && val > 0) {
        catBudgets[cat.id] = val;
      }
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(budgetProvider.notifier).saveBudget(
            totalBudget: total,
            categoryBudgets: catBudgets,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Budget saved successfully!'),
            backgroundColor: Color(0xFF00B894),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving budget: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final budget = ref.watch(budgetProvider);
    final totalSpent = ref.watch(monthlySpendingProvider);
    final remaining = ref.watch(remainingBudgetProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveBudget,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Save',
                    style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Budget progress header
          if (budget != null) ...[
            BudgetProgressCard(
              totalBudget: budget.totalBudget,
              totalSpent: totalSpent,
              remaining: remaining,
            ),
            const SizedBox(height: 20),
          ],

          // Month label
          Text(
            AppHelpers.formatMonthYear(DateTime.now()),
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Set your spending limits',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5)),
          ),
          const SizedBox(height: 16),

          // Overall budget input
          _buildBudgetField(
            controller: _budgetController,
            label: 'Total Monthly Budget',
            icon: Icons.account_balance_wallet_rounded,
            iconColor: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),

          // Category budgets header
          Text(
            'Category Budgets (optional)',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            'Set limits for individual spending categories',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5)),
          ),
          const SizedBox(height: 12),

          // Per-category budget fields
          ...kCategories.map((cat) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildCategoryBudgetRow(
                  cat, _catControllers[cat.id]!, theme),
            );
          }),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveBudget,
              child: const Text('Save Budget'),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildBudgetField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color iconColor,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: iconColor, size: 20),
        prefixText: '₹ ',
        hintText: '0',
      ),
    );
  }

  Widget _buildCategoryBudgetRow(
    ExpenseCategory cat,
    TextEditingController controller,
    ThemeData theme,
  ) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: cat.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(cat.icon, color: cat.color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Text(
            cat.name,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 14, fontFamily: 'Poppins'),
            decoration: InputDecoration(
              prefixText: '₹ ',
              hintText: 'No limit',
              hintStyle:
                  TextStyle(fontSize: 12, color: Colors.grey.shade400),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}

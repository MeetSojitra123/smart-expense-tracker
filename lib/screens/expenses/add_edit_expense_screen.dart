// lib/screens/expenses/add_edit_expense_screen.dart
// Screen for adding or editing an expense with auto-categorization

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../models/expense_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/expense_provider.dart';
import '../../utils/auto_categorizer.dart';
import '../../utils/constants.dart';

class AddEditExpenseScreen extends ConsumerStatefulWidget {
  /// Pass an existing expense to enter edit mode; null = add mode
  final ExpenseModel? expense;

  const AddEditExpenseScreen({super.key, this.expense});

  @override
  ConsumerState<AddEditExpenseScreen> createState() =>
      _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends ConsumerState<AddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  late String _selectedCategory;
  late DateTime _selectedDate;
  bool _isLoading = false;
  String? _suggestedCategory;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _amountController.text = widget.expense!.amount.toStringAsFixed(2);
      _notesController.text = widget.expense!.notes;
      _selectedCategory = widget.expense!.category;
      _selectedDate = widget.expense!.date;
    } else {
      _selectedCategory = 'food';
      _selectedDate = DateTime.now();
    }

    // Listen to notes changes for auto-categorization
    _notesController.addListener(_onNotesChanged);
  }

  void _onNotesChanged() {
    final text = _notesController.text;
    if (text.length >= 3) {
      final suggested = AutoCategorizer.suggestCategory(text);
      if (suggested != _suggestedCategory && suggested != _selectedCategory) {
        setState(() => _suggestedCategory = suggested);
      }
    } else {
      setState(() => _suggestedCategory = null);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final userId =
        ref.read(currentUserIdProvider) ?? 'guest';
    final amount = double.parse(_amountController.text);

    try {
      if (_isEditing) {
        final updated = widget.expense!.copyWith(
          amount: amount,
          category: _selectedCategory,
          date: _selectedDate,
          notes: _notesController.text.trim(),
          isSynced: false,
        );
        await ref.read(expenseProvider.notifier).updateExpense(updated);
      } else {
        final newExpense = ExpenseModel(
          id: const Uuid().v4(),
          userId: userId,
          amount: amount,
          category: _selectedCategory,
          date: _selectedDate,
          notes: _notesController.text.trim(),
        );
        await ref.read(expenseProvider.notifier).addExpense(newExpense);
      }

      // Check budget alerts after adding
      final spent = ref.read(monthlySpendingProvider);
      await ref.read(budgetProvider.notifier).checkBudgetAlerts(spent);

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Expense' : 'Add Expense'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            TextButton(
              onPressed: _saveExpense,
              child: Text(
                _isEditing ? 'Update' : 'Save',
                style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Amount field
            _buildAmountField(theme),
            const SizedBox(height: 20),

            // Category selector
            Text('Category',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _buildCategoryGrid(theme, isDark),
            const SizedBox(height: 20),

            // Auto-categorization suggestion banner
            if (_suggestedCategory != null) _buildSuggestionBanner(theme),

            // Date picker
            _buildDatePicker(theme, isDark),
            const SizedBox(height: 16),

            // Notes field
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'e.g. Lunch at Zomato, Uber ride...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveExpense,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(_isEditing ? 'Update Expense' : 'Save Expense'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountField(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Amount',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
              fontFamily: 'Poppins',
            ),
            hintText: '0.00',
            hintStyle: TextStyle(
                fontSize: 28,
                color: theme.colorScheme.onSurface.withOpacity(0.2)),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Please enter an amount';
            final amount = double.tryParse(v);
            if (amount == null || amount <= 0) return 'Enter a valid amount';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCategoryGrid(ThemeData theme, bool isDark) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kCategories.map((cat) {
        final isSelected = _selectedCategory == cat.id;
        return GestureDetector(
          onTap: () => setState(() {
            _selectedCategory = cat.id;
            _suggestedCategory = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? cat.color.withOpacity(0.15)
                  : isDark
                      ? const Color(0xFF1A1A2E)
                      : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? cat.color : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(cat.icon,
                    color: isSelected
                        ? cat.color
                        : theme.colorScheme.onSurface.withOpacity(0.4),
                    size: 18),
                const SizedBox(width: 6),
                Text(
                  cat.name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? cat.color
                        : theme.colorScheme.onSurface.withOpacity(0.6),
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSuggestionBanner(ThemeData theme) {
    final cat = getCategoryById(_suggestedCategory!);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cat.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cat.color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 16, color: cat.color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Suggested category: ${cat.name}',
              style: TextStyle(
                  fontSize: 12, color: cat.color, fontFamily: 'Poppins'),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _selectedCategory = _suggestedCategory!;
              _suggestedCategory = null;
            }),
            style: TextButton.styleFrom(
                foregroundColor: cat.color,
                padding: EdgeInsets.zero,
                minimumSize: const Size(50, 30)),
            child: const Text('Apply', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker(ThemeData theme, bool isDark) {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF16213E) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isDark
                  ? const Color(0xFF2D3436)
                  : Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                color: theme.colorScheme.primary, size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Date',
                    style: TextStyle(
                        fontSize: 11,
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.5),
                        fontFamily: 'Poppins')),
                Text(
                  DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins'),
                ),
              ],
            ),
            const Spacer(),
            Icon(Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}

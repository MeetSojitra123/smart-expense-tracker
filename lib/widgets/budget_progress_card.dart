// lib/widgets/budget_progress_card.dart
// Budget summary card with animated progress bar

import 'package:flutter/material.dart';
import '../utils/helpers.dart';

class BudgetProgressCard extends StatelessWidget {
  final double totalBudget;
  final double totalSpent;
  final double remaining;

  const BudgetProgressCard({
    super.key,
    required this.totalBudget,
    required this.totalSpent,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = totalBudget > 0
        ? (totalSpent / totalBudget).clamp(0.0, 1.0)
        : 0.0;
    final isOverBudget = totalSpent > totalBudget && totalBudget > 0;
    final isWarning = progress >= 0.8 && !isOverBudget;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverBudget
              ? [const Color(0xFFFF6B6B), const Color(0xFFFF8E8E)]
              : isWarning
                  ? [const Color(0xFFFFA502), const Color(0xFFFFD32A)]
                  : [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withBlue(220),
                    ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isOverBudget
                    ? Colors.red
                    : isWarning
                        ? Colors.orange
                        : theme.colorScheme.primary)
                .withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Monthly Budget',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontFamily: 'Poppins',
                ),
              ),
              if (totalBudget > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isOverBudget
                        ? '🚨 Over Budget'
                        : isWarning
                            ? '⚠️ 80% Used'
                            : '✅ On Track',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Total spent display
          Text(
            AppHelpers.formatCurrency(totalSpent),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            'of ${AppHelpers.formatCurrency(totalBudget)} budget',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 16),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),

          // Remaining
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isOverBudget
                    ? 'Over by ${AppHelpers.formatCurrency(totalSpent - totalBudget)}'
                    : '${AppHelpers.formatCurrency(remaining)} remaining',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Poppins',
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}% used',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

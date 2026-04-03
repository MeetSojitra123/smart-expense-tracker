// lib/screens/analytics/analytics_screen.dart
// Analytics dashboard with pie chart (category), bar chart (trends), and insights

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/expense_provider.dart';
import '../../services/database_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider) ?? 'guest';
    final monthYear = AppHelpers.getMonthYearKey(DateTime.now());
    final categoryTotals = DatabaseService.getCategoryTotals(userId, monthYear);
    final monthlyTrends = DatabaseService.getMonthlyTrends(userId, 6);
    final insights = ref.read(expenseProvider.notifier).getInsights();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Pie chart ─────────────────────────────────────────────────── //
          _SectionHeader(title: 'Spending by Category', subtitle: AppHelpers.formatMonthYear(DateTime.now())),
          const SizedBox(height: 12),
          categoryTotals.isEmpty
              ? _EmptyChart(message: 'No spending data for this month')
              : _CategoryPieChart(totals: categoryTotals, isDark: isDark, theme: theme),

          const SizedBox(height: 28),

          // ── Bar chart ─────────────────────────────────────────────────── //
          const _SectionHeader(
              title: 'Monthly Trends', subtitle: 'Last 6 months'),
          const SizedBox(height: 12),
          _MonthlyBarChart(trends: monthlyTrends, isDark: isDark, theme: theme),

          const SizedBox(height: 28),

          // ── Insights ──────────────────────────────────────────────────── //
          const _SectionHeader(title: 'Spending Insights', subtitle: ''),
          const SizedBox(height: 12),
          ...insights.map((insight) => _InsightTile(text: insight, theme: theme)),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ── Section header ───────────────────────────────────────────────────────── //
class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        if (subtitle.isNotEmpty)
          Text(subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.4))),
      ],
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────── //
class _EmptyChart extends StatelessWidget {
  final String message;
  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(
              color:
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
        ),
      ),
    );
  }
}

// ── Pie chart widget ─────────────────────────────────────────────────────── //
class _CategoryPieChart extends StatefulWidget {
  final Map<String, double> totals;
  final bool isDark;
  final ThemeData theme;

  const _CategoryPieChart(
      {required this.totals, required this.isDark, required this.theme});

  @override
  State<_CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<_CategoryPieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final entries = widget.totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<double>(0, (s, e) => s + e.value);

    return Column(
      children: [
        Container(
          height: 220,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.isDark
                ? const Color(0xFF16213E)
                : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2)),
            ],
          ),
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.touchedSection == null) {
                      _touchedIndex = -1;
                      return;
                    }
                    _touchedIndex =
                        response.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              sections: entries.asMap().entries.map((entry) {
                final i = entry.key;
                final catId = entry.value.key;
                final amount = entry.value.value;
                final cat = getCategoryById(catId);
                final isTouched = i == _touchedIndex;
                final pct = (amount / total * 100).toStringAsFixed(1);

                return PieChartSectionData(
                  color: cat.color,
                  value: amount,
                  title: isTouched ? '$pct%' : '',
                  radius: isTouched ? 70 : 55,
                  titleStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                  badgeWidget: isTouched
                      ? null
                      : Icon(cat.icon, size: 14, color: Colors.white),
                  badgePositionPercentageOffset: 0.8,
                );
              }).toList(),
              centerSpaceRadius: 50,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Legend
        ...entries.map((e) {
          final cat = getCategoryById(e.key);
          final pct = (e.value / total * 100).toStringAsFixed(1);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                        color: cat.color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(cat.name,
                      style: const TextStyle(
                          fontSize: 13, fontFamily: 'Poppins')),
                ),
                Text(AppHelpers.formatCurrency(e.value),
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cat.color,
                        fontFamily: 'Poppins')),
                const SizedBox(width: 8),
                Text('($pct%)',
                    style: TextStyle(
                        fontSize: 11,
                        color: widget.theme.colorScheme.onSurface
                            .withOpacity(0.4),
                        fontFamily: 'Poppins')),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ── Bar chart widget ─────────────────────────────────────────────────────── //
class _MonthlyBarChart extends StatelessWidget {
  final Map<String, double> trends;
  final bool isDark;
  final ThemeData theme;

  const _MonthlyBarChart(
      {required this.trends, required this.isDark, required this.theme});

  @override
  Widget build(BuildContext context) {
    final entries = trends.entries.toList();
    final maxY = entries.isEmpty
        ? 10000.0
        : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b) * 1.3;

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16213E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY == 0 ? 10000 : maxY,
          barGroups: entries.asMap().entries.map((entry) {
            final i = entry.key;
            final amount = entry.value.value;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: amount,
                  color: theme.colorScheme.primary,
                  width: 22,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY == 0 ? 10000 : maxY,
                    color: theme.colorScheme.primary.withOpacity(0.08),
                  ),
                ),
              ],
            );
          }).toList(),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= entries.length) return const SizedBox();
                  final key = entries[idx].key; // "2026-04"
                  final parts = key.split('-');
                  final month = [
                    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                  ][int.parse(parts[1])];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(month,
                        style: TextStyle(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface
                                .withOpacity(0.5),
                            fontFamily: 'Poppins')),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 50,
                getTitlesWidget: (value, meta) {
                  return Text(AppHelpers.formatCompact(value),
                      style: TextStyle(
                          fontSize: 9,
                          color: theme.colorScheme.onSurface
                              .withOpacity(0.4),
                          fontFamily: 'Poppins'));
                },
              ),
            ),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            getDrawingHorizontalLine: (v) => FlLine(
              color: theme.colorScheme.onSurface.withOpacity(0.05),
              strokeWidth: 1,
            ),
            drawVerticalLine: false,
          ),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

// ── Insight tile ──────────────────────────────────────────────────────────── //
class _InsightTile extends StatelessWidget {
  final String text;
  final ThemeData theme;

  const _InsightTile({required this.text, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF16213E)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Text(text,
          style: theme.textTheme.bodyMedium
              ?.copyWith(height: 1.4)),
    );
  }
}

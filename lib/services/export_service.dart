// lib/services/export_service.dart
// Export expenses to CSV and share via device share sheet

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/expense_model.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class ExportService {
  /// Export a list of expenses to a CSV file and open the share sheet
  static Future<void> exportToCSV(List<ExpenseModel> expenses) async {
    // CSV header row
    final rows = <List<dynamic>>[
      ['Date', 'Category', 'Amount (₹)', 'Notes'],
    ];

    // Data rows
    for (final e in expenses) {
      rows.add([
        AppHelpers.formatDateForCsv(e.date),
        getCategoryById(e.category).name,
        e.amount.toStringAsFixed(2),
        e.notes,
      ]);
    }

    // Add summary total row
    final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    rows.add(['', 'TOTAL', total.toStringAsFixed(2), '']);

    // Convert to CSV string
    final csvData = const ListToCsvConverter().convert(rows);

    // Write to temporary file
    final dir = await getTemporaryDirectory();
    final fileName =
        'fintrack_expenses_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(csvData);

    // Share the file
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'FinTrack Expense Export',
      text: 'Here are your FinTrack expenses (${expenses.length} records).',
    );
  }
}

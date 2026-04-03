// test/widget_test.dart
// Basic widget test for FinTrack app

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_expense_tracker/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build FinTrackApp and trigger a frame.
    await tester.pumpWidget(const FinTrackApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

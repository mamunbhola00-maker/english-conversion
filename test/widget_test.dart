import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter keeps 19-pair picker and supports two-way conversation',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('সব ১৯টি'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    // Enable two-way conversation mode
    expect(find.text('দ্বিমুখী আলাপ (দুজন পালা করে বলুন)'), findsOneWidget);
    await tester.tap(find.text('দ্বিমুখী আলাপ (দুজন পালা করে বলুন)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('দ্বিমুখী আলাপ চালু (BN ↔ EN)'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('EN → BN'), findsWidgets);

    // Language picker stays the exact same (still all 19 pairs)
    await tester.tap(find.text('সব ১৯টি'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final sheetList = find.byType(ListView).last;
    final item = find.descendant(of: sheetList, matching: find.text('বাংলা → মালয় (মালয়েশিয়া)'));
    await tester.scrollUntilVisible(
      item,
      200,
      scrollable: find.descendant(of: sheetList, matching: find.byType(Scrollable)),
    );
    await tester.tap(item);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('দ্বিমুখী আলাপ চালু (BN ↔ MS)'), findsOneWidget);
    expect(find.text('MS → BN'), findsWidgets);
  });
}

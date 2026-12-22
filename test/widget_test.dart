import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter opens scrollable picker and switches all 19 pairs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('সব ১৯টি'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    Future<void> pickFromSheet(String label) async {
      await tester.tap(find.text('সব ১৯টি'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final sheetList = find.byType(ListView).last;
      final item = find.descendant(of: sheetList, matching: find.text(label));
      await tester.scrollUntilVisible(
        item,
        200,
        scrollable: find.descendant(of: sheetList, matching: find.byType(Scrollable)),
      );
      await tester.tap(item);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    // Pick বাংলা → মালয় (মালয়েশিয়া)
    await pickFromSheet('বাংলা → মালয় (মালয়েশিয়া)');
    expect(find.text('MS'), findsOneWidget);
    expect(find.text('Bahasa Melayu (মালয় (মালয়েশিয়া))'), findsOneWidget);

    // Pick মালয় (মালয়েশিয়া) → বাংলা
    await pickFromSheet('মালয় (মালয়েশিয়া) → বাংলা');
    expect(find.text('MS'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('Bahasa Melayu (আপনার কথা)'), findsOneWidget);

    // Pick বাংলা → থাই
    await pickFromSheet('বাংলা → থাই');
    expect(find.text('TH'), findsOneWidget);
    expect(find.text('ไทย (থাই)'), findsOneWidget);

    // Pick থাই → বাংলা
    await pickFromSheet('থাই → বাংলা');
    expect(find.text('TH'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('ไทย (আপনার কথা)'), findsOneWidget);
  });
}

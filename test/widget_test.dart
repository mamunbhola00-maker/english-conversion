import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter opens scrollable picker and switches all 15 pairs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('সব ১৫টি'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    Future<void> pickFromSheet(String label) async {
      await tester.tap(find.text('সব ১৫টি'));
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

    // Pick বাংলা → ফরাসি
    await pickFromSheet('বাংলা → ফরাসি');
    expect(find.text('FR'), findsOneWidget);
    expect(find.text('Français (ফরাসি)'), findsOneWidget);

    // Pick উর্দু (পাকিস্তান) → বাংলা
    await pickFromSheet('উর্দু (পাকিস্তান) → বাংলা');
    expect(find.text('UR'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('اردو (আপনার কথা)'), findsOneWidget);

    // Pick ইংরেজি → ফরাসি
    await pickFromSheet('ইংরেজি → ফরাসি');
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('FR'), findsOneWidget);

    // Pick ফরাসি → ইংরেজি
    await pickFromSheet('ফরাসি → ইংরেজি');
    expect(find.text('FR'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Français (আপনার কথা)'), findsOneWidget);
  });
}

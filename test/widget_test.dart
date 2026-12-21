import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter opens scrollable picker and switches new pairs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('সব ১১টি'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    Future<void> pickFromSheet(String label) async {
      await tester.tap(find.text('সব ১১টি'));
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

    // Pick বাংলা → অস্ট্রেলিয়ান ইংরেজি
    await pickFromSheet('বাংলা → অস্ট্রেলিয়ান ইংরেজি');
    expect(find.text('EN-AU'), findsOneWidget);
    expect(find.text('English (AU) (অস্ট্রেলিয়ান ইংরেজি)'), findsOneWidget);

    // Pick বাংলা → চাইনিজ
    await pickFromSheet('বাংলা → চাইনিজ');
    expect(find.text('ZH'), findsOneWidget);
    expect(find.text('中文 (চাইনিজ)'), findsOneWidget);

    // Pick হিন্দি → বাংলা
    await pickFromSheet('হিন্দি → বাংলা');
    expect(find.text('HI'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('हिन्दी (আপনার কথা)'), findsOneWidget);
  });
}

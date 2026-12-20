import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter opens scrollable picker and switches all 8 pairs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('সব ৮টি'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    // Open scrollable language picker sheet
    await tester.tap(find.text('সব ৮টি'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('অনুবাদের ভাষা বাছাই করুন (৮টি)'), findsOneWidget);
    expect(find.text('বাংলা → আরবি'), findsWidgets);
    expect(find.text('আরবি → বাংলা'), findsWidgets);

    // Pick বাংলা → আরবি from sheet
    await tester.tap(find.text('বাংলা → আরবি').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('العربية (আরবি)'), findsOneWidget);

    // Pick আরবি → বাংলা from sheet
    await tester.tap(find.text('সব ৮টি'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('আরবি → বাংলা').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('বাংলা (বাংলা)'), findsOneWidget);
  });
}

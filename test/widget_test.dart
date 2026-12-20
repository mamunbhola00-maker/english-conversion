import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter home screen renders key elements', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('বাংলা → ইংরেজি'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Flash'), findsOneWidget);
    expect(find.text('শুরু করুন'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
  });
}

import 'package:english_conversion_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interpreter switches across all 8 language directions', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BnEnInterpreterApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // All 8 direction pills visible
    expect(find.text('BN → EN'), findsOneWidget);
    expect(find.text('BN → DE'), findsOneWidget);
    expect(find.text('BN → AR'), findsOneWidget);
    expect(find.text('AR → BN'), findsOneWidget);
    expect(find.text('EN → BN'), findsOneWidget);
    expect(find.text('EN → DE'), findsOneWidget);
    expect(find.text('DE → BN'), findsOneWidget);
    expect(find.text('DE → EN'), findsOneWidget);
    expect(find.text('Developed By Mamun Golder'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);

    // Switch to বাংলা → আরবি
    await tester.tap(find.text('BN → AR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('العربية (আরবি)'), findsOneWidget);

    // Switch to আরবি → বাংলা
    await tester.tap(find.text('AR → BN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('বাংলা (বাংলা)'), findsOneWidget);

    // Switch to বাংলা → জার্মান
    await tester.tap(find.text('BN → DE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('BN'), findsOneWidget);
    expect(find.text('DE'), findsOneWidget);
    expect(find.text('Deutsch (জার্মান)'), findsOneWidget);

    // Switch to ইংরেজি → বাংলা
    await tester.tap(find.text('EN → BN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);

    // Switch to ইংরেজি → জার্মান
    await tester.tap(find.text('EN → DE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('DE'), findsOneWidget);

    // Switch to জার্মান → ইংরেজি
    await tester.tap(find.text('DE → EN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('DE'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    // Switch to জার্মান → বাংলা
    await tester.tap(find.text('DE → BN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('DE'), findsOneWidget);
    expect(find.text('BN'), findsOneWidget);
  });
}

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:urdu_book_studio/web/web_paywall.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('web paywall rejects invalid codes and unlocks with a valid code',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MaterialApp(
      home: WebPaywallGate(child: Text('APP')),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unlock Urdu Book Studio Web'), findsOneWidget);
    expect(find.text('APP'), findsNothing);

    final unlockButton = find.widgetWithText(FilledButton, 'Unlock web app');

    await tester.enterText(find.byType(TextField).first, 'WRONG');
    await tester.ensureVisible(unlockButton);
    await tester.tap(unlockButton);
    await tester.pump();

    expect(find.text('Invalid unlock code.'), findsOneWidget);
    expect(find.text('APP'), findsNothing);

    await tester.enterText(
        find.byType(TextField).first, WebPaywallConfig.unlockCodes.first);
    await tester.ensureVisible(unlockButton);
    await tester.tap(unlockButton);
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(WebPaywallConfig.storageKey), isTrue);
  });

  testWidgets(
      'web paywall skips the gate when this browser is already unlocked',
      (tester) async {
    SharedPreferences.setMockInitialValues({WebPaywallConfig.storageKey: true});

    await tester.pumpWidget(const MaterialApp(
      home: WebPaywallGate(child: Text('APP')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    expect(find.textContaining('Unlock Urdu Book Studio Web'), findsNothing);
  });

  testWidgets('admin sign-in unlocks without payment', (tester) async {
    var unlocked = false;
    final passwordHash =
        sha256.convert(utf8.encode('test-password')).toString();

    await tester.pumpWidget(MaterialApp(
      home: WebPaywallScreen(
        onUnlocked: () async => unlocked = true,
        admins: [
          WebAdmin(email: 'owner@example.com', passwordHash: passwordHash)
        ],
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Admin login'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));

    expect(find.widgetWithText(OutlinedButton, 'Admin unlock'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'owner@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'wrong-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(find.text('Admin sign-in failed.'), findsOneWidget);
    expect(unlocked, isFalse);

    await tester.enterText(find.byType(TextField).at(2), 'test-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();

    expect(unlocked, isTrue);
  });
}

import 'dart:convert';

import 'package:dentasuite/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/mock_api.dart';

void main() {
  group('DentaSuite login', () {
    testWidgets('requires credentials without calling the API', (
      tester,
    ) async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });

      await withMockClient(client, () async {
        await tester.pumpWidget(const DentaSuiteApp());
        await tester.tap(find.text('LOG IN'));
        await tester.pump();

        expect(
          find.text('Please enter your username and password.'),
          findsOneWidget,
        );
        expect(requestCount, 0);
      });
    });

    testWidgets('toggles password visibility', (tester) async {
      await tester.pumpWidget(const DentaSuiteApp());
      final passwordField = tester.widgetList<TextField>(
        find.byType(TextField),
      ).elementAt(1);

      expect(passwordField.obscureText, isTrue);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      final visiblePasswordField = tester.widgetList<TextField>(
        find.byType(TextField),
      ).elementAt(1);
      expect(visiblePasswordField.obscureText, isFalse);
    });

    testWidgets('shows a rejected login error and stays on login', (
      tester,
    ) async {
      final client = MockClient(
        (_) async => http.Response(
          '{"message":"Invalid credentials"}',
          401,
        ),
      );

      await withMockClient(client, () async {
        await tester.pumpWidget(const DentaSuiteApp());
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'staff');
        await tester.enterText(fields.at(1), 'incorrect');
        await tester.tap(find.text('LOG IN'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Sign in to DentaSuite'), findsOneWidget);
        expect(find.text('Invalid credentials'), findsOneWidget);
      });
    });
  });
}

import 'package:dentasuite/model/user.dart';
import 'package:dentasuite/screens/change_password_screen.dart';
import 'package:dentasuite/screens/patient/add_patient_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/mock_api.dart';

void main() {
  testWidgets('empty new-patient form shows required errors without a request', (
    tester,
  ) async {
    var requestCount = 0;
    final client = MockClient((_) async {
      requestCount++;
      return http.Response('{}', 200);
    });

    await withMockClient(client, () async {
      await tester.pumpWidget(
        const MaterialApp(home: AddPatientScreen()),
      );
      await tester.ensureVisible(find.text('Save Patient'));
      await tester.tap(find.text('Save Patient'));
      await tester.pumpAndSettle();

      expect(find.text('Full name is required.'), findsOneWidget);
      expect(find.text('Contact number is required.'), findsOneWidget);
      expect(requestCount, 0);
    });
  });

  testWidgets('invalid password confirmation is rejected before the API call', (
    tester,
  ) async {
    var requestCount = 0;
    final client = MockClient((_) async {
      requestCount++;
      return http.Response('{}', 200);
    });
    const user = AppUser(
      id: '1',
      username: 'staff',
      email: 'staff@example.com',
      firstName: 'Test',
      lastName: 'Staff',
      contactNumber: '',
      userLevel: 2,
    );

    await withMockClient(client, () async {
      await tester.pumpWidget(
        const MaterialApp(home: ChangePasswordScreen(user: user)),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'current123');
      await tester.enterText(find.byType(TextFormField).at(1), 'newpass123');
      await tester.enterText(find.byType(TextFormField).at(2), 'mismatch');
      await tester.tap(find.text('Update Password'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(requestCount, 0);
    });
  });
}

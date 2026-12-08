import 'dart:convert';

import 'package:dentasuite/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/mock_api.dart';

http.Response _jsonResponse(Object body, [int statusCode = 200]) {
  return http.Response(jsonEncode(body), statusCode);
}

Map<String, dynamic> _patientPayload() => {
  'ok': true,
  'patients': [
    {
      'patient': {
        'p_id': 'P-1',
        'p_name': 'Mia Santos',
        'p_contact': '09123456789',
        'p_gender': 'Female',
        'p_birthday': '1995-05-10',
      },
      'medical': {},
    },
  ],
};

List<Map<String, dynamic>> _dentalRecords() => List.generate(32, (index) {
  return {
    'tooth_no': index + 1,
    'center_color': 'FFFFFF',
    'top_color': 'FFFFFF',
    'bottom_color': 'FFFFFF',
    'right_color': 'FFFFFF',
    'left_color': 'FFFFFF',
    'is_missing': false,
    'is_extraction': false,
    'is_unerupted': false,
  };
});

Future<void> _loginAs(WidgetTester tester, int userLevel) async {
  await tester.pumpWidget(const DentaSuiteApp());
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'test-user');
  await tester.enterText(fields.at(1), 'password');
  await tester.tap(find.text('LOG IN'));
  await tester.pumpAndSettle();
  expect(find.text('DentaSuite'), findsOneWidget);

  if (userLevel == 0) {
    expect(find.text('Accounts'), findsOneWidget);
  } else if (userLevel == 1) {
    expect(find.text('Certificates'), findsOneWidget);
  } else {
    expect(find.text('Certificates'), findsNothing);
    expect(find.text('Accounts'), findsNothing);
  }
}

void main() {
  testWidgets(
    'dentist logs in, opens a patient chart, marks a tooth missing, and saves',
    (tester) async {
      List<dynamic>? savedTeeth;
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);

        if (request.url.path.endsWith('/login') &&
            request.method == 'POST') {
          return _jsonResponse({
            'user': {
              'a_id': 'U-1',
              'a_username': 'dentist',
              'a_userlvl': 1,
              'a_firstname': 'Ada',
              'a_lastname': 'Lovelace',
            },
          });
        }

        if (request.url.path.endsWith('/patients') &&
            request.method == 'GET') {
          return _jsonResponse(_patientPayload());
        }

        if (request.url.path.endsWith('/treatment_history') &&
            request.method == 'GET') {
          return _jsonResponse({'treatment_history': []});
        }

        if (request.url.path.endsWith('/dental_records') &&
            request.method == 'GET') {
          expect(request.url.queryParameters['p_id'], 'P-1');
          return _jsonResponse({'teeth': _dentalRecords()});
        }

        if (request.url.path.endsWith('/dental_records') &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          savedTeeth = body['teeth'] as List<dynamic>;
          return _jsonResponse({'ok': true});
        }

        return _jsonResponse({'message': 'Unexpected request'}, 404);
      });

      await withMockClient(client, () async {
        await _loginAs(tester, 1);

        await tester.tap(find.text('Patients'));
        await tester.pumpAndSettle();
        expect(find.text('Mia Santos'), findsOneWidget);

        await tester.tap(find.text('Mia Santos'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(Tab, 'Dental Chart'));
        await tester.pumpAndSettle();
        expect(find.text('32 tooth/teeth with records'), findsOneWidget);

        final missingToothButton = find.byIcon(Icons.not_interested_outlined);
        await tester.ensureVisible(missingToothButton.first);
        await tester.tap(missingToothButton.first);
        await tester.pump();

        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(find.text('Dental records saved successfully!'), findsOneWidget);
        expect(savedTeeth, isNotNull);
        expect(savedTeeth, hasLength(32));
        final firstTooth = savedTeeth!.cast<Map<String, dynamic>>().first;
        expect(firstTooth['p_id'], 'P-1');
        expect(firstTooth['tooth_no'], 1);
        expect(firstTooth['is_missing'], isTrue);
        expect(
          requests.every(
            (request) =>
                request.url.host ==
                '3c64tbzmtd.execute-api.ap-southeast-2.amazonaws.com',
          ),
          isTrue,
        );
      });
    },
  );

  testWidgets('administrator can navigate to Accounts with mocked staff data', (
    tester,
  ) async {
    var staffRequestSeen = false;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return _jsonResponse({
          'user': {
            'a_id': 'U-2',
            'a_username': 'admin',
            'a_userlvl': 0,
            'a_firstname': 'Admin',
            'a_lastname': 'User',
          },
        });
      }

      if (request.url.path.endsWith('/patients')) {
        return _jsonResponse({'ok': true, 'patients': []});
      }

      if (request.url.path.endsWith('/staff')) {
        staffRequestSeen = true;
        return _jsonResponse({'staff': []});
      }

      return _jsonResponse({'treatment_history': []});
    });

    await withMockClient(client, () async {
      await _loginAs(tester, 0);
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();

      expect(find.text('Staff Accounts'), findsOneWidget);
      expect(staffRequestSeen, isTrue);
    });
  });
}

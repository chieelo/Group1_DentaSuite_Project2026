import 'dart:convert';

import 'package:dentasuite/config/app_config.dart';
import 'package:dentasuite/service/login_service.dart';
import 'package:dentasuite/service/patient_service.dart';
import 'package:dentasuite/service/treatment_history_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/mock_api.dart';

void main() {
  group('LoginService', () {
    test('trims username and maps a successful nested user response', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'user': {
              'a_id': '10',
              'a_username': 'dentist',
              'a_userlvl': 1,
              'a_firstname': 'Ada',
              'a_lastname': 'Lovelace',
            },
          }),
          200,
        );
      });

      final user = await withMockClient(
        client,
        () => LoginService().loginRequest(
          username: ' dentist ',
          password: 'secret',
        ),
      );

      expect(capturedRequest.url, Uri.parse(AppConfig.loginUrl));
      expect(capturedRequest.method, 'POST');
      expect(jsonDecode(capturedRequest.body), {
        'a_username': 'dentist',
        'a_password': 'secret',
      });
      expect(user.id, '10');
      expect(user.isDentist, isTrue);
    });

    test('reports rejected credentials and malformed or invalid user data',
        () async {
      final rejectedClient = MockClient(
        (_) async => http.Response('{"message":"Invalid credentials"}', 401),
      );

      await expectLater(
        withMockClient(
          rejectedClient,
          () => LoginService().loginRequest(
            username: 'test',
            password: 'wrong',
          ),
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('Invalid credentials'),
          ),
        ),
      );

      final malformedClient = MockClient(
        (_) async => http.Response('not json', 200),
      );
      await expectLater(
        withMockClient(
          malformedClient,
          () => LoginService().loginRequest(
            username: 'test',
            password: 'secret',
          ),
        ),
        throwsA(isA<Exception>()),
      );

      final invalidRoleClient = MockClient(
        (_) async => http.Response(
          '{"user":{"a_id":"10","a_userlvl":9}}',
          200,
        ),
      );
      await expectLater(
        withMockClient(
          invalidRoleClient,
          () => LoginService().loginRequest(
            username: 'test',
            password: 'secret',
          ),
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('invalid user role'),
          ),
        ),
      );
    });
  });

  group('PatientService', () {
    test('maps nested patient and medical fields', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'ok': true,
            'patients': [
              {
                'patient': {
                  'p_id': 'P-1',
                  'p_name': 'Mia Santos',
                  'p_contact': '09123456789',
                  'p_gender': 'Female',
                },
                'medical': {
                  'has_asthma': true,
                  'allergy_latex': false,
                },
              },
            ],
          }),
          200,
        ),
      );

      final patients = await withMockClient(
        client,
        () => PatientService().getPatients(),
      );

      expect(patients, hasLength(1));
      expect(patients.single['id'], 'P-1');
      expect(patients.single['name'], 'Mia Santos');
      expect(patients.single['phone'], '09123456789');
      expect(patients.single['has_asthma'], 'Yes');
      expect(patients.single['allergy_latex'], 'No');
    });

    test('rejects unsuccessful and malformed API responses', () async {
      final unsuccessfulClient = MockClient(
        (_) async => http.Response('{"ok":false,"message":"Unavailable"}', 503),
      );
      await expectLater(
        withMockClient(
          unsuccessfulClient,
          () => PatientService().getPatients(),
        ),
        throwsA(isA<Exception>()),
      );

      final missingListClient = MockClient(
        (_) async => http.Response('{"ok":true}', 200),
      );
      await expectLater(
        withMockClient(
          missingListClient,
          () => PatientService().getPatients(),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('TreatmentHistoryService', () {
    test('loads and maps treatment histories', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          '{"treatment_history":[{"t_id":"T-1","p_id":"P-1",'
          '"tooth_no":12,"procedure_name":"Filling",'
          '"treatment_date":"2026-03-01","status":"Completed"}]}',
          200,
        );
      });

      final treatments = await withMockClient(
        client,
        () => TreatmentHistoryService().getTreatmentHistories(pId: 'P-1'),
      );

      expect(capturedRequest.url.queryParameters['p_id'], 'P-1');
      expect(treatments, hasLength(1));
      expect(treatments.single.tId, 'T-1');
      expect(treatments.single.toothNo, 12);
      expect(treatments.single.status, 'Completed');
    });

    test('rejects missing IDs without making an HTTP request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });

      await expectLater(
        withMockClient(
          client,
          () => TreatmentHistoryService().getTreatmentHistory('  '),
        ),
        throwsA(isA<Exception>()),
      );

      expect(requestCount, 0);
    });
  });
}

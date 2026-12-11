import 'package:dentasuite/model/dental_record.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:dentasuite/model/treatment_history.dart';
import 'package:dentasuite/model/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppUser', () {
    test('maps API values, full name, role, and role flags', () {
      final user = AppUser.fromJson({
        'a_id': 7,
        'a_username': 'dentist',
        'a_email': 'dentist@example.com',
        'a_firstname': 'Ada',
        'a_lastname': 'Lovelace',
        'a_contactnumber': 12345,
        'a_userlvl': '1',
      });

      expect(user.id, '7');
      expect(user.fullName, 'Ada Lovelace');
      expect(user.contactNumber, '12345');
      expect(user.role, 'DENTIST');
      expect(user.isDentist, isTrue);
      expect(user.isAdmin, isFalse);
      expect(user.isAssistant, isFalse);
    });

    test('handles unknown roles and missing optional string values', () {
      final user = AppUser.fromJson({'a_userlvl': '8'});

      expect(user.fullName, ' ');
      expect(user.role, 'UNKNOWN');
      expect(user.isAdmin, isFalse);
      expect(user.isDentist, isFalse);
      expect(user.isAssistant, isFalse);
    });
  });

  group('Staff', () {
    test('normalizes string API fields and boolean status', () {
      final staff = Staff.fromJson({
        'a_id': 12,
        'a_username': 'assistant',
        'a_firstname': 'Grace',
        'a_lastname': 'Hopper',
        'a_userlvl': '2',
        'a_status': 'TRUE',
        'created_at': '2026-01-02',
      });

      expect(staff.id, '12');
      expect(staff.fullName, 'Grace Hopper');
      expect(staff.role, 'Assistant');
      expect(staff.accountStatus, 'Active');
      expect(staff.createdAt, '2026-01-02');
    });

    test('uses safe defaults for invalid role and inactive values', () {
      final staff = Staff.fromJson({
        'a_userlvl': 'invalid',
        'a_status': 'yes',
      });

      expect(staff.role, 'Admin');
      expect(staff.accountStatus, 'Inactive');
    });
  });

  group('TreatmentHistory', () {
    test('reads supported ID aliases and optional values', () {
      final treatment = TreatmentHistory.fromJson({
        'treatment_id': 23,
        'p_id': 5,
        'tooth_no': '16',
        'procedure_name': 'Filling',
        'notes': 'Small cavity',
        'treatment_date': '2026-02-03',
      });

      expect(treatment.tId, '23');
      expect(treatment.pId, '5');
      expect(treatment.toothNo, 16);
      expect(treatment.description, 'Small cavity');
      expect(treatment.status, 'Planned');
      expect(treatment.toJson(), {
        't_id': '23',
        'p_id': '5',
        'tooth_no': 16,
        'procedure_name': 'Filling',
        'description': 'Small cavity',
        'treatment_date': '2026-02-03',
        'status': 'Planned',
      });
    });

    test('uses an empty ID when no supported key is present', () {
      final treatment = TreatmentHistory.fromJson({
        'id': ' null ',
        'tooth_no': 'not a number',
      });

      expect(treatment.tId, isEmpty);
      expect(treatment.toothNo, isNull);
    });
  });

  group('DentalRecord', () {
    test('parses colors and boolean API representations', () {
      final record = DentalRecord.fromJson({
        'tooth_no': '1',
        'center_color': '#33AAFF',
        'top_color': '00FF00',
        'bottom_color': null,
        'right_color': '#000000',
        'left_color': 'invalid',
        'is_missing': 'TRUE',
        'is_extraction': 1,
        'is_unerupted': false,
      });

      expect(record.toothNo, 1);
      expect(record.centerColor, const Color(0xFF33AAFF));
      expect(record.topColor, const Color(0xFF00FF00));
      expect(record.bottomColor, const Color(0xFFFFFFF0));
      expect(record.rightColor, const Color(0xFF000000));
      expect(record.leftColor, const Color(0xFFFFFFF0));
      expect(record.isMissing, isTrue);
      expect(record.isExtraction, isTrue);
      expect(record.isUnerupted, isFalse);
    });

    test('serializes colors and preserves unmodified values in copies', () {
      const record = DentalRecord(
        toothNo: 4,
        centerColor: Color(0xFFFFFFF0),
        topColor: Color(0xFFFF0000),
        bottomColor: Color(0xFF0000FF),
        rightColor: Color(0xFFFFFFF0),
        leftColor: Color(0xFFFFFFF0),
        isMissing: false,
        isExtraction: false,
        isUnerupted: true,
      );

      final updated = record.copyWith(isMissing: true);

      expect(updated.toothNo, 4);
      expect(updated.isMissing, isTrue);
      expect(updated.isUnerupted, isTrue);
      expect(updated.topColor, record.topColor);
      expect(updated.toJson('P-4'), {
        'p_id': 'P-4',
        'tooth_no': 4,
        'is_extraction': false,
        'is_missing': true,
        'is_unerupted': true,
        'top_color': '#FF0000',
        'bottom_color': '#0000FF',
        'left_color': '#FFFFF0',
        'right_color': '#FFFFF0',
        'center_color': '#FFFFF0',
      });
    });
  });
}

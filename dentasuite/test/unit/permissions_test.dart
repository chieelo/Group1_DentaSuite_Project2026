import 'package:dentasuite/config/permissions.dart';
import 'package:dentasuite/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser userWithLevel(int userLevel) => AppUser(
  id: '1',
  username: 'test',
  email: 'test@example.com',
  firstName: 'Test',
  lastName: 'User',
  contactNumber: '',
  userLevel: userLevel,
);

void main() {
  test('administrator can manage accounts and clinical records', () {
    final permissions = Permissions(userWithLevel(0));

    expect(permissions.canManageAccounts, isTrue);
    expect(permissions.canManageTreatments, isTrue);
    expect(permissions.canEditToothChart, isTrue);
    expect(permissions.canManageMedicalHistory, isTrue);
    expect(permissions.canIssueCertificates, isFalse);
  });

  test('dentist can manage clinical records and issue certificates', () {
    final permissions = Permissions(userWithLevel(1));

    expect(permissions.canManageAccounts, isFalse);
    expect(permissions.canManageTreatments, isTrue);
    expect(permissions.canEditToothChart, isTrue);
    expect(permissions.canManageMedicalHistory, isTrue);
    expect(permissions.canIssueCertificates, isTrue);
  });

  test('assistant can view but not manage restricted records', () {
    final permissions = Permissions(userWithLevel(2));

    expect(permissions.canAccessPatients, isTrue);
    expect(permissions.canAddPatients, isTrue);
    expect(permissions.canUpdatePatients, isTrue);
    expect(permissions.canViewTreatments, isTrue);
    expect(permissions.canManageAccounts, isFalse);
    expect(permissions.canManageTreatments, isFalse);
    expect(permissions.canEditToothChart, isFalse);
    expect(permissions.canManageMedicalHistory, isFalse);
    expect(permissions.canIssueCertificates, isFalse);
  });
}

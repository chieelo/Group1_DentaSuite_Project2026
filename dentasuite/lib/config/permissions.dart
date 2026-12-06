
import '../model/user.dart';

class Permissions {
  final AppUser user;

  const Permissions(this.user);

  // PATIENTS
  bool get canAccessPatients => true;
  bool get canAddPatients => true;
  bool get canUpdatePatients => true;

  // TREATMENTS
  bool get canViewTreatments => true;

  bool get canManageTreatments =>
      user.isAdmin || user.isDentist;

  // TOOTH CHART
  bool get canViewToothChart => true;

  bool get canEditToothChart =>
      user.isAdmin || user.isDentist;

  // MEDICAL HISTORY
  bool get canViewMedicalHistory => true;

  bool get canManageMedicalHistory =>
      user.isAdmin || user.isDentist;

  // APPOINTMENTS
  bool get canViewAppointments => true;

  bool get canAddAppointments => user.isAssistant;

  bool get canUpdateAppointments => user.isAssistant;

  bool get canDeleteAppointments => user.isAssistant;

  bool get canManageAppointments => user.isAssistant;

  // ACCOUNTS
  bool get canManageAccounts => user.isAdmin;

  // CERTIFICATES
  bool get canIssueCertificates => user.isDentist;
}

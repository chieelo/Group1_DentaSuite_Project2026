import 'package:intl/intl.dart';

class Appointment {
  final String aId;
  final String firstName;
  final String lastName;
  final String email;
  final String procedureName;
  final DateTime appointmentDate;
  final String appointmentTime;
  final String dentistId;
  final String status;

  const Appointment({
    required this.aId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.procedureName,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.dentistId,
    required this.status,
  });

  String get patientName => '$firstName $lastName';

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final rawDate = json['appointment_date']?.toString() ?? '';

    DateTime parsedDate;

    try {
      if (rawDate.contains('-')) {
        parsedDate = DateFormat('yyyy-MM-dd').parseStrict(rawDate);
      } else {
        parsedDate = DateFormat('MM/dd/yyyy').parseStrict(rawDate);
      }
    } catch (e) {
      throw FormatException(
        'Invalid appointment date: $rawDate',
      );
    }

    return Appointment(
      aId: json['a_id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      procedureName: json['procedure_name']?.toString() ?? '',
      appointmentDate: parsedDate,
      appointmentTime: json['appointment_time']?.toString() ?? '',
      dentistId: json['dentist_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
    );
  }
}

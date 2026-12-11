import 'dart:convert';

import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/service/api_client.dart';

class AppointmentService {
  static const String baseUrl =
      'https://3c64tbzmtd.execute-api.ap-southeast-2.amazonaws.com/dev/appointments';

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Future<List<Appointment>> getAppointments() async {
    final response = await apiClient.get(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    print('GET APPOINTMENTS STATUS: ${response.statusCode}');
    print('GET APPOINTMENTS RESPONSE: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Failed to load appointments: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid appointment response format.');
    }

    if (decoded['ok'] != true) {
      throw Exception('API returned an unsuccessful response.');
    }

    final List<dynamic> data = decoded['appointments'] ?? [];

    return data
        .where(
          (item) =>
              item is Map &&
              item['a_id'] != null &&
              item['a_id'].toString() != 'COUNTER',
        )
        .map((item) => Appointment.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> createAppointment({
    required String firstName,
    required String lastName,
    required String email,
    required String procedureId,
    required String procedureName,
    required String appointmentDate,
    required String appointmentTime,
    required String dentistId,
  }) async {
    final body = {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'procedure_id': procedureId,
      'procedure_name': procedureName,
      'appointment_date': appointmentDate,
      'appointment_time': appointmentTime,
      'dentist_id': dentistId,
    };

    final response = await apiClient.put(
      Uri.parse(baseUrl),
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create appointment: ${response.body}');
    }
  }

  Future<void> updateAppointment({
    required String appointmentId,
    required Map<String, dynamic> updates,
  }) async {
    final body = {'a_id': appointmentId, 'updates': updates};

    print('UPDATE APPOINTMENT REQUEST: ${jsonEncode(body)}');

    final response = await apiClient.patch(
      Uri.parse(baseUrl),
      headers: headers,
      body: jsonEncode(body),
    );

    print('UPDATE APPOINTMENT STATUS: ${response.statusCode}');
    print('UPDATE APPOINTMENT RESPONSE: ${response.body}');

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to update appointment: ${response.body}');
    }
  }

  Future<void> deleteAppointment(String appointmentId) async {
    final response = await apiClient.delete(
      Uri.parse('$baseUrl/$appointmentId'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete appointment: ${response.body}');
    }
  }
}

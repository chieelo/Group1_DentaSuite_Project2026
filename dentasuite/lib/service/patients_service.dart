import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:dentasuite/service/api_client.dart';

import '../config/app_config.dart';

class PatientsService {
  static const _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Future<List<Map<String, String>>> fetchPatients() async {
    final response = await apiClient.get(
      Uri.parse(AppConfig.patientsUrl),
      headers: _headers,
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Unable to load patients (${response.statusCode}).',
      );
    }

    final rows = decoded['patients'];
    if (rows is! List) {
      throw Exception(
        'Unexpected GET /patients response: patients list missing.',
      );
    }

    return rows
        .whereType<Map>()
        .map((row) => _toAppPatient(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<Map<String, dynamic>> createPatient(
    Map<String, dynamic> requestBody,
  ) async {
    final response = await apiClient.post(
      Uri.parse(AppConfig.patientsUrl),
      headers: _headers,
      body: jsonEncode(requestBody),
    );
    final decoded = _decodeResponse(response);
    _ensureSuccess(response, decoded, 'create patient');
    return decoded;
  }

  Future<Map<String, dynamic>> updatePatient(
    String id,
    Map<String, dynamic> requestBody,
  ) async {
    final response = await apiClient.patch(
      Uri.parse(AppConfig.patientUrl(Uri.encodeComponent(id))),
      headers: _headers,
      body: jsonEncode(requestBody),
    );
    final decoded = _decodeResponse(response);
    _ensureSuccess(response, decoded, 'update patient');
    return decoded;
  }

  Future<void> deletePatient(String id) async {
    final response = await apiClient.delete(
      Uri.parse(AppConfig.patientUrl(Uri.encodeComponent(id))),
      headers: _headers,
    );
    final decoded = _decodeResponse(response);
    _ensureSuccess(response, decoded, 'delete patient');
  }

  Future<List<Map<String, dynamic>>> fetchDentalRecords(String pId) async {
    final uri = Uri.parse(AppConfig.dentalRecordsUrl)
        .replace(queryParameters: {'p_id': pId});

    final response = await apiClient.get(uri, headers: _headers);

    if (kDebugMode) {
      debugPrint('Dental Records URL: $uri');
      debugPrint('Dental Records Status: ${response.statusCode}');
      debugPrint('Dental Records Body: ${response.body}');
    }

    final decoded = _decodeResponse(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Unable to retrieve dental records (${response.statusCode}).',
      );
    }

    if (decoded['ok'] == false) {
      throw Exception(
        decoded['message']?.toString() ?? 'Unable to retrieve dental records.',
      );
    }

    dynamic teeth = decoded['teeth'];

    if (teeth == null && decoded['data'] is Map) {
      teeth = decoded['data']['teeth'];
    }

    if (teeth is! List) {
      throw Exception(
        'Unexpected dental records response: teeth list is missing.',
      );
    }

    return teeth
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  Future<void> updateDentalRecords(
    String patientId,
    List<Map<String, dynamic>> teeth,
  ) async {
    final uri = Uri.parse(AppConfig.dentalRecordsUrl);

    final teethWithPatientId = teeth.map((tooth) {
      return {...tooth, 'p_id': patientId};
    }).toList();

    final response = await apiClient.patch(
      uri,
      headers: _headers,
      body: jsonEncode({'teeth': teethWithPatientId}),
    );

    if (kDebugMode) {
      debugPrint('Update Dental Records URL: $uri');
      debugPrint('Update Dental Records Status: ${response.statusCode}');
      debugPrint('Update Dental Records Body: ${response.body}');
    }

    final decoded = _decodeResponse(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (decoded['error'] ??
                decoded['message'] ??
                'Unable to update dental records.')
            .toString(),
      );
    }

    if (decoded['ok'] == false) {
      throw Exception(
        decoded['message']?.toString() ?? 'Unable to update dental records.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw Exception('The server returned an unexpected response.');
    } on FormatException {
      throw Exception('The server returned invalid JSON.');
    }
  }

  void _ensureSuccess(
    http.Response response,
    Map<String, dynamic> decoded,
    String action,
  ) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Unable to $action (${response.statusCode}).',
      );
    }
  }

  Map<String, String> _toAppPatient(Map<String, dynamic> row) {
    final patient = row['patient'] is Map
        ? Map<String, dynamic>.from(row['patient'] as Map)
        : row;
    final medical = row['medical'] is Map
        ? Map<String, dynamic>.from(row['medical'] as Map)
        : <String, dynamic>{};

    String value(dynamic input) => input?.toString() ?? '';

    return {
      'id': value(patient['p_id']),
      'name': value(patient['p_name']),
      'phone': value(patient['p_contact']),
      'gender': value(patient['p_gender']),
      'email': value(patient['p_email']),
      'address': value(patient['p_address']),
      'birthday': value(patient['p_birthday']),
      'civilStatus': value(patient['p_civilstatus']),
      'occupation': value(patient['p_occupation']),
      'registeredAt': value(patient['p_dateregistered']),
      'medicalData': jsonEncode(medical),
    };
  }
}

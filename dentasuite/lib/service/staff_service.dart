import 'dart:convert';
import 'package:dentasuite/config/app_config.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:http/http.dart' as http;

class StaffService {
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Map<String, dynamic> _parseResponse(http.Response response) {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Invalid response from server.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected server response.');
    }

    if (decoded['body'] != null) {
      dynamic body = decoded['body'];

      if (body is String) {
        try {
          body = jsonDecode(body);
        } catch (_) {
          throw Exception('Invalid response body from server.');
        }
      }

      if (body is Map<String, dynamic>) {
        decoded = body;
      }
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Request failed. Status: ${response.statusCode}',
      );
    }

    if (decoded['success'] == false) {
      throw Exception(
        decoded['message']?.toString() ?? 'Request failed.',
      );
    }

    return decoded;
  }

  Future<List<Staff>> getStaffList() async {
    final response = await http.get(
      Uri.parse(AppConfig.staffUrl),
      headers: _headers,
    );

    final data = _parseResponse(response);
    final staffData = data['staff'];

    if (staffData is! List) {
      throw Exception('Staff list was not returned.');
    }

    return staffData
        .whereType<Map<String, dynamic>>()
        .map((item) => Staff.fromJson(item))
        .toList();
  }

  Future<Staff> createStaff({
    required String username,
    required String password,
    required String firstName,
    required String lastName,
    required String email,
    required String contactNumber,
    required int userLevel,
    required bool status,
  }) async {
    final response = await http.post(
      Uri.parse(AppConfig.staffUrl),
      headers: _headers,
      body: jsonEncode({
        'a_username': username.trim(),
        'a_password': password,
        'a_firstname': firstName.trim(),
        'a_lastname': lastName.trim(),
        'a_email': email.trim(),
        'a_contactnumber': contactNumber.trim(),
        'a_userlvl': userLevel,
        'a_status': status,
      }),
    );

    final data = _parseResponse(response);
    final staffData = data['staff'];

    if (staffData is! Map<String, dynamic>) {
      throw Exception('Created staff information was not returned.');
    }

    return Staff.fromJson(staffData);
  }

  Future<Staff> updateStaff({
  required String id,
  required String firstName,
  required String lastName,
  required String email,
  required String contactNumber,
  }) async {
    final response = await http.put(
      Uri.parse(AppConfig.staffUrl),
      headers: _headers,
      body: jsonEncode({
        'a_id': id,
        'a_firstname': firstName.trim(),
        'a_lastname': lastName.trim(),
        'a_email': email.trim(),
        'a_contactnumber': contactNumber.trim(),
      }),
    );

    final data = _parseResponse(response);
    final staffData = data['staff'];

    if (staffData is! Map<String, dynamic>) {
      throw Exception('Updated staff information was not returned.');
    }

    return Staff.fromJson(staffData);
  }

  Future<String> deleteStaff(String id) async {
    final uri = Uri.parse(AppConfig.staffUrl).replace(
      queryParameters: {
        'a_id': id,
      },
    );

    final response = await http.delete(
      uri,
      headers: _headers,
    );

    final data = _parseResponse(response);

    return data['message']?.toString() ??
        'Staff account deleted successfully.';
  }

  Future<List<Staff>> searchStaff({
    required String id,
    required String query,
  }) async {
    final uri = Uri.parse('${AppConfig.staffUrl}/$id').replace(
      queryParameters: {
        'q': query.trim(),
      },
    );

    final response = await http.get(
      uri,
      headers: _headers,
    );

    final data = _parseResponse(response);
    final staffData = data['staff'];

    if (staffData is! List) {
      throw Exception('Staff search results were not returned.');
    }

    return staffData
        .whereType<Map<String, dynamic>>()
        .map((item) => Staff.fromJson(item))
        .toList();
  }
}

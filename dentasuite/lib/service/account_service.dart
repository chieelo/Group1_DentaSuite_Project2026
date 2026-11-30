import 'dart:convert';
import 'package:dentasuite/config/app_config.dart';
import 'package:dentasuite/model/user.dart';
import 'package:http/http.dart' as http;

class AccountService {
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

    return decoded;
  }

  Future<AppUser> getOwnAccount(String userId) async {
    final uri = Uri.parse(AppConfig.updateAccountUrl).replace(
      queryParameters: {'a_id': userId},
    );

    final response = await http.get(
      uri,
      headers: _headers,
    );

    final data = _parseResponse(response);
    final userData = data['user'] ?? data['data'];

    if (userData is! Map<String, dynamic>) {
      throw Exception('Account information was not returned.');
    }

    return AppUser.fromJson(userData);
  }

  // PATCH: Update the logged-in user's account details.
  Future<AppUser> updateOwnAccount({
    required String userId,
    required String firstName,
    required String lastName,
    required String email,
    required String contactNumber,
  }) async {
    final response = await http.patch(
      Uri.parse(AppConfig.updateAccountUrl),
      headers: _headers,
      body: jsonEncode({
        'a_id': userId,
        'a_firstname': firstName.trim(),
        'a_lastname': lastName.trim(),
        'a_email': email.trim(),
        'a_contactnumber': contactNumber.trim(),
      }),
    );

    final data = _parseResponse(response);
    final userData = data['user'] ?? data['data'];

    if (userData is! Map<String, dynamic>) {
      throw Exception('Updated account information was not returned.');
    }

    return AppUser.fromJson(userData);
  }

  Future<String> changePassword({
    required String username,
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await http.put(
      Uri.parse(AppConfig.changePasswordUrl),
      headers: _headers,
      body: jsonEncode({
        'a_username': username,
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      }),
    );

    final data = _parseResponse(response);

    if (data['success'] == false) {
      throw Exception(
        data['message']?.toString() ?? 'Password change failed.',
      );
    }

    return data['message']?.toString() ??
        'Password updated successfully.';
  }
}

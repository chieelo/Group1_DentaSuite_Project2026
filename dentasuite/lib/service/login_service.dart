import 'dart:convert';

import 'package:dentasuite/config/app_config.dart';
import 'package:dentasuite/model/user.dart';
import 'package:dentasuite/service/session_service.dart';
import 'package:flutter/foundation.dart';
import 'package:dentasuite/service/api_client.dart';

class LoginService {
  Future<AppUser> loginRequest({
    required String username,
    required String password,
  }) async {
    final response = await apiClient.post(
      Uri.parse(AppConfig.loginUrl),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'a_username': username.trim(), 'a_password': password}),
    );

    Map<String, dynamic> responseData = {};

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        responseData = decoded;
      }
    } catch (_) {
      throw Exception('Invalid response from server.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        responseData['message']?.toString() ??
            'Login failed. Status: ${response.statusCode}',
      );
    }

    final userData =
        responseData['user'] ?? responseData['data'] ?? responseData;

    if (userData is! Map<String, dynamic> ||
        userData['a_id'] == null ||
        userData['a_userlvl'] == null) {
      throw Exception(
        'Login succeeded, but the server did not return valid user information.',
      );
    }

    if (kDebugMode) {
      debugPrint('USER DATA: $userData');
      debugPrint('USER LEVEL: ${userData['a_userlvl']}');
      debugPrint('USER LEVEL TYPE: ${userData['a_userlvl'].runtimeType}');
    }

    final loginUser = AppUser.fromJson(userData);

    if (loginUser.userLevel < 0 || loginUser.userLevel > 3) {
      throw Exception('Your account has an invalid user role.');
    }

    // Save the raw user data so the user stays logged in after refresh/restart.
    await SessionService.save(userData);

    return loginUser;
  }
}

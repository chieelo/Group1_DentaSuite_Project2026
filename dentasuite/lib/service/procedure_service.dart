import 'dart:convert';

import 'package:dentasuite/config/app_config.dart';
import 'package:http/http.dart' as http;
import 'package:dentasuite/service/api_client.dart';

import '../model/procedure.dart';

class ProcedureService {
  static const String _baseUrl = AppConfig.proceduresUrl;

  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  /// IDs are stored as strings in the database (e.g. "2"), so send them as strings.
  String _idValue(String id) => id.trim();

  Uri _itemUrl(String id) {
    return Uri.parse(_baseUrl)
        .replace(queryParameters: {'procedure_id': _idValue(id)});
  }

  Future<List<Procedure>> getProcedures() async {
    final response = await apiClient.get(
      Uri.parse(_baseUrl),
      headers: _headers,
    );

    final decoded = _decode(response);
    _checkResponse(response, decoded, 'retrieve procedures');

    dynamic data = decoded;

    if (decoded is Map) {
      data = decoded['procedures'] ?? decoded['data'] ?? decoded['records'];
    }

    if (data is! List) {
      throw Exception('Invalid procedures list response.');
    }

    return data
        .where((item) => item is Map)
        .map((item) => Procedure.fromJson(Map<String, dynamic>.from(item)))
        // Skip the backend's auto-increment counter row and empty records.
        .where(
          (p) =>
              p.procedureId.toUpperCase() != 'COUNTER' &&
              p.procedureName.isNotEmpty,
        )
        .toList();
  }

  Future<Map<String, dynamic>> createProcedure(
    Map<String, dynamic> requestBody,
  ) async {
    final response = await apiClient.post(
      Uri.parse(_baseUrl),
      headers: _headers,
      body: jsonEncode(requestBody),
    );

    final decoded = _decode(response);
    _checkResponse(response, decoded, 'create procedure');

    return _asMap(decoded);
  }

  Future<Map<String, dynamic>> updateProcedure(
    String id,
    Map<String, dynamic> requestBody,
  ) async {
    _requireId(id);

    final response = await apiClient.patch(
      Uri.parse(_baseUrl),
      headers: _headers,
      body: jsonEncode({'procedure_id': _idValue(id), 'updates': requestBody}),
    );

    final decoded = _decode(response);
    _checkResponse(response, decoded, 'update procedure');

    return _asMap(decoded);
  }

  Future<Map<String, dynamic>> deleteProcedure(String id) async {
    _requireId(id);

    final response = await apiClient.delete(
      _itemUrl(id),
      headers: _headers,
      body: jsonEncode({'procedure_id': _idValue(id)}),
    );

    final decoded = _decode(response);
    _checkResponse(response, decoded, 'delete procedure');

    return _asMap(decoded);
  }

  void _requireId(String id) {
    if (id.trim().isEmpty || id.trim() == '0') {
      throw Exception('Procedure ID is missing.');
    }
  }

  dynamic _decode(http.Response response) {
    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw Exception('Invalid JSON response from server.');
    }
  }

  Map<String, dynamic> _asMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    return {};
  }

  void _checkResponse(http.Response response, dynamic decoded, String action) {
    String? message;

    if (decoded is Map) {
      message = decoded['message']?.toString();

      if (decoded['ok'] == false || decoded['success'] == false) {
        throw Exception(message ?? 'Unable to $action.');
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(message ?? 'Unable to $action (${response.statusCode}).');
    }
  }
}

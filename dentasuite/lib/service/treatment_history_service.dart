import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:dentasuite/service/api_client.dart';

import '../config/app_config.dart';
import '../model/treatment_history.dart';

class TreatmentHistoryService {
  static const String _updateDeleteBaseUrl =
      'https://3c64tbzmtd.execute-api.ap-southeast-2.amazonaws.com/dev/treatment_history';

  static Uri _updateDeleteUrl(String tId) {
    return Uri.parse(_updateDeleteBaseUrl)
        .replace(queryParameters: {'t_id': tId.trim()});
  }

  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Future<List<TreatmentHistory>> getTreatmentHistories({
    required String pId,
  }) async {
    final uri = Uri.parse(AppConfig.treatmentHistoryUrl)
        .replace(queryParameters: {'p_id': pId});

    final response = await apiClient.get(uri, headers: _headers);

    final decoded = _decode(response);

    _checkResponse(response, decoded, 'retrieve treatment histories');

    dynamic data = decoded;

    if (decoded is Map) {
      data =
          decoded['treatment_history'] ??
          decoded['treatment_histories'] ??
          decoded['data'] ??
          decoded['records'] ??
          decoded['treatments'];
    }

    if (data == null) {
      throw Exception('No treatment history list found in API response.');
    }

    if (data is! List) {
      throw Exception('Invalid treatment history list response.');
    }

    return data.map((item) {
      if (item is! Map) {
        throw Exception('Invalid treatment record.');
      }

      return TreatmentHistory.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<TreatmentHistory> getTreatmentHistory(String tId) async {
    _requireId(tId);

    final response = await apiClient.get(
      Uri.parse(AppConfig.treatmentHistoryByIdUrl(tId)),
      headers: _headers,
    );

    final decoded = _decode(response);

    _checkResponse(response, decoded, 'retrieve treatment history');

    dynamic data = decoded;

    if (decoded is Map) {
      data =
          decoded['treatment_history'] ??
          decoded['data'] ??
          decoded['record'] ??
          decoded['treatment'] ??
          decoded;
    }

    if (data is List && data.length == 1) {
      data = data.first;
    }

    if (data is! Map) {
      throw Exception('Invalid treatment history response.');
    }

    return TreatmentHistory.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Map<String, dynamic>> createTreatmentHistory(
    Map<String, dynamic> requestBody,
  ) async {
    final response = await apiClient.post(
      Uri.parse(AppConfig.treatmentHistoryUrl),
      headers: _headers,
      body: jsonEncode(requestBody),
    );

    final decoded = _decode(response);

    _checkResponse(response, decoded, 'create treatment history');

    return _asMap(decoded);
  }

  // FIX: PATCH to /treatment_history, with t_id in the URL and the body.
  Future<Map<String, dynamic>> updateTreatmentHistory(
    String tId,
    Map<String, dynamic> requestBody,
  ) async {
    _requireId(tId);

    final response = await apiClient.patch(
      _updateDeleteUrl(tId),
      headers: _headers,
      body: jsonEncode({...requestBody, 't_id': tId.trim()}),
    );

    final decoded = _decode(response);

    _checkResponse(response, decoded, 'update treatment history');

    return _asMap(decoded);
  }

  Future<Map<String, dynamic>> deleteTreatmentHistory(String tId) async {
    _requireId(tId);

    final response = await apiClient.delete(
      _updateDeleteUrl(tId),
      headers: _headers,
      body: jsonEncode({'t_id': tId.trim()}),
    );

    final decoded = _decode(response);

    _checkResponse(response, decoded, 'delete treatment history');

    return _asMap(decoded);
  }

  void _requireId(String tId) {
    final id = tId.trim();

    if (id.isEmpty || id == '0') {
      throw Exception(
        'Treatment ID is missing. Check that the API returns "t_id" '
        'for each treatment record.',
      );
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
      throw Exception(
        message ??
            'Unable to $action '
                '(${response.statusCode}).',
      );
    }
  }
}

import 'dart:async';

import 'package:http/http.dart' as http;

import 'package:dentasuite/service/connectivity_service.dart';

class NetworkException implements Exception {
  const NetworkException(this.message, {this.isTimeout = false});

  final String message;
  final bool isTimeout;

  @override
  String toString() => message;
}

class ApiClient extends http.BaseClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const Duration requestTimeout = Duration(seconds: 20);

  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      final response = await _inner.send(request).timeout(requestTimeout);
      ConnectivityService.instance.reportSuccess();
      return response;
    } on TimeoutException {
      ConnectivityService.instance.reportFailure();
      throw const NetworkException(
        'The server is taking too long to respond. '
        'Please check your connection and try again.',
        isTimeout: true,
      );
    } on http.ClientException {
      ConnectivityService.instance.reportFailure();
      throw const NetworkException(
        'Unable to connect. Please check your internet connection '
        'and try again.',
      );
    }
  }
}

final ApiClient apiClient = ApiClient.instance;

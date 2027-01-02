import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiConflictException extends ApiException {
  final Map<String, dynamic> response;

  const ApiConflictException(super.message, this.response);
}

class ApiClient {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://scenex-backend-2v73.onrender.com/',
  );
  static const Duration _requestTimeout = Duration(seconds: 20);

  static Uri _uri(String path) {
    final baseUrl = _configuredBaseUrl.isEmpty
        ? (kDebugMode ? 'http://10.0.2.2:5000' : '')
        : _configuredBaseUrl;

    if (baseUrl.isEmpty) {
      throw const ApiException(
        'API_BASE_URL must be configured for this build.',
      );
    }

    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null ||
        !baseUri.hasAuthority ||
        (baseUri.scheme != 'https' &&
            !(kDebugMode && baseUri.scheme == 'http'))) {
      throw const ApiException(
        'The API URL must use HTTPS outside debug builds.',
      );
    }

    return Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');
  }

  static Future<Map<String, dynamic>> get(String path, {String? token}) {
    return _send(() => http.get(_uri(path), headers: _headers(token)));
  }

  static Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    bool allowConflictResponse = false,
  }) {
    return _send(
      () => http.post(
        _uri(path),
        headers: _headers(token),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
      allowConflictResponse: allowConflictResponse,
    );
  }

  static Future<Map<String, dynamic>> put(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) {
    return _send(
      () => http.put(
        _uri(path),
        headers: _headers(token),
        body: jsonEncode(body),
      ),
    );
  }

  static Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send(
      () => http.delete(
        _uri(path),
        headers: _headers(token),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  static Map<String, String> _headers(String? token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  static Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    bool allowConflictResponse = false,
  }) async {
    late final http.Response response;
    try {
      response = await request().timeout(_requestTimeout);
    } on TimeoutException {
      throw const ApiException('The request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('The server returned an invalid response.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('The server returned an invalid response.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message'] ?? decoded['error'];
      final errorMessage = message is String && message.trim().isNotEmpty
          ? message
          : 'Request failed (${response.statusCode}).';
      if (allowConflictResponse &&
          response.statusCode == 409 &&
          decoded['conflict'] == true) {
        throw ApiConflictException(errorMessage, decoded);
      }
      throw ApiException(errorMessage, statusCode: response.statusCode);
    }

    return decoded;
  }
}

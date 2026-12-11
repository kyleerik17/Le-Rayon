import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class NetworkUnavailable implements Exception {
  const NetworkUnavailable();
  @override
  String toString() => 'Connexion au serveur impossible.';
}

class ApiClient {
  ApiClient({http.Client? httpClient, FlutterSecureStorage? secureStorage})
    : _http = httpClient ?? http.Client(),
      _storage = secureStorage ?? const FlutterSecureStorage() {
    if (kReleaseMode && _baseUri.scheme != 'https') {
      throw StateError('LE RAYON exige une adresse HTTPS dans cette version.');
    }
  }

  static const _configuredBase = String.fromEnvironment(
    'STOCKPRO_API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/',
  );
  static const _accessKey = 'stockpro.access';
  static const _refreshKey = 'stockpro.refresh';

  final http.Client _http;
  final FlutterSecureStorage _storage;
  final Uri _baseUri = Uri.parse(
    _configuredBase.endsWith('/') ? _configuredBase : '$_configuredBase/',
  );

  Future<bool> get hasSession async =>
      (await _storage.read(key: _accessKey)) != null;

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final response = await _sendRaw(
      'POST',
      'auth/token/',
      body: {'email': email.trim(), 'password': password},
    );
    final payload = _decode(response);
    await _storeTokens(payload);
    return payload;
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String businessName,
    String phone = '',
  }) async {
    final response = await _sendRaw(
      'POST',
      'auth/register/',
      body: {
        'email': email.trim(),
        'password': password,
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
        'business_name': businessName.trim(),
      },
    );
    final payload = _decode(response);
    final tokens = payload['tokens'];
    if (tokens is Map<String, dynamic>) await _storeTokens(tokens);
    return payload;
  }

  Future<void> signOut() async {
    final refresh = await _storage.read(key: _refreshKey);
    if (refresh != null) {
      try {
        await _http
            .post(
              _baseUri.resolve('auth/logout/'),
              headers: const {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'refresh': refresh}),
            )
            .timeout(const Duration(seconds: 4));
      } on SocketException {
        // The local session is still cleared when offline.
      } on TimeoutException {
        // The local session is still cleared when offline.
      } on http.ClientException {
        // The local session is still cleared when offline.
      }
    }
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _request('GET', path, query: query);
  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _request('POST', path, body: body);
  Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _request('PATCH', path, body: body);

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = _baseUri.resolve(path).replace(queryParameters: query);
    var access = await _storage.read(key: _accessKey);
    var response = await _send(method, uri, access, body);
    if (response.statusCode == 401 && await _refresh()) {
      access = await _storage.read(key: _accessKey);
      response = await _send(method, uri, access, body);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_message(response), statusCode: response.statusCode);
    }
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    String? token,
    Map<String, dynamic>? body,
  ) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (token != null) headers['Authorization'] = 'Bearer $token';
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _http
          .send(request)
          .timeout(const Duration(seconds: 12));
      return http.Response.fromStream(streamed);
    } on SocketException {
      throw const NetworkUnavailable();
    } on TimeoutException {
      throw const NetworkUnavailable();
    } on http.ClientException {
      throw const NetworkUnavailable();
    }
  }

  Future<http.Response> _sendRaw(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = _baseUri.resolve(path);
    try {
      final response = await _http
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_message(response), statusCode: response.statusCode);
      }
      return response;
    } on SocketException {
      throw const NetworkUnavailable();
    } on TimeoutException {
      throw const NetworkUnavailable();
    } on http.ClientException {
      throw const NetworkUnavailable();
    }
  }

  Future<bool> _refresh() async {
    final refresh = await _storage.read(key: _refreshKey);
    if (refresh == null) {
      await signOut();
      return false;
    }
    try {
      final response = await _http
          .post(
            _baseUri.resolve('auth/token/refresh/'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': refresh}),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await signOut();
        return false;
      }
      await _storeTokens(jsonDecode(response.body) as Map<String, dynamic>);
      return true;
    } on SocketException {
      throw const NetworkUnavailable();
    } on TimeoutException {
      throw const NetworkUnavailable();
    } on http.ClientException {
      throw const NetworkUnavailable();
    }
  }

  Future<void> _storeTokens(Map<String, dynamic> payload) async {
    final access = payload['access']?.toString();
    final refresh = payload['refresh']?.toString();
    if (access == null || access.isEmpty)
      throw const ApiException(
        'Le serveur n’a pas renvoyé de jeton de connexion.',
      );
    await _storage.write(key: _accessKey, value: access);
    if (refresh != null && refresh.isNotEmpty)
      await _storage.write(key: _refreshKey, value: refresh);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return <String, dynamic>{};
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  String _message(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final detail =
            decoded['detail'] ?? decoded['message'] ?? decoded['error'];
        if (detail != null) return detail.toString();
        for (final value in decoded.values) {
          if (value is List && value.isNotEmpty) return value.first.toString();
        }
      }
    } catch (_) {
      // Return a short status message for non-JSON server errors.
    }
    return switch (response.statusCode) {
      400 => 'Vérifie les informations saisies.',
      401 => 'Ta session a expiré. Reconnecte-toi.',
      403 => 'Ton profil ne permet pas cette action.',
      404 => 'Cette information est introuvable.',
      429 => 'Trop de tentatives. Réessaie plus tard.',
      >= 500 => 'Le serveur rencontre un problème. Réessaie dans un instant.',
      _ => 'La demande n’a pas abouti (${response.statusCode}).',
    };
  }
}

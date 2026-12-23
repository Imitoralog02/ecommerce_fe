import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

abstract interface class SessionStorage {
  Future<String?> readRefresh();
  Future<void> writeRefresh(String? token);
}

class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage();
  static const _key = 'neora_refresh_token';
  static const _storage = FlutterSecureStorage();
  @override
  Future<String?> readRefresh() => _storage.read(key: _key);
  @override
  Future<void> writeRefresh(String? token) async {
    if (token == null) {
      await _storage.delete(key: _key);
    } else {
      await _storage.write(key: _key, value: token);
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.status, this.message, [this.code]);
  final int status;
  final String message;
  final String? code;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    SessionStorage? storage,
    String? baseUrl,
    this.requestTimeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _storage = storage ?? const SecureSessionStorage(),
       baseUrl =
           baseUrl ??
           const String.fromEnvironment(
             'API_BASE_URL',
             defaultValue: 'http://10.0.2.2:8080/api/v1',
           );

  final http.Client _client;
  final SessionStorage _storage;
  final String baseUrl;
  final Duration requestTimeout;
  String? _accessToken;
  String? _refreshToken;
  Future<void>? _refreshing;
  Future<void>? _restoring;
  Future<void> _storageWrites = Future<void>.value();
  int _sessionVersion = 0;
  String? userId;
  bool get isAuthenticated => _accessToken != null;
  int get sessionVersion => _sessionVersion;

  Future<void> restoreSession() {
    if (isAuthenticated) return Future<void>.value();
    final inFlight = _restoring;
    if (inFlight != null) return inFlight;
    final future = _restoreSession(_sessionVersion);
    _restoring = future;
    return future.whenComplete(() {
      if (identical(_restoring, future)) _restoring = null;
    });
  }

  Future<void> _restoreSession(int version) async {
    try {
      final saved = await _storage.readRefresh();
      if (version != _sessionVersion || isAuthenticated) return;
      _refreshToken = saved;
      if (saved == null) return;
      await _refreshOnce();
    } on ApiException catch (error) {
      if (version == _sessionVersion &&
          (error.status == 400 || error.status == 401)) {
        try {
          await clearSession();
        } catch (_) {
          // Local memory is cleared even if secure storage is unavailable.
        }
      }
    } catch (_) {
      // Keep the refresh token when the gateway is temporarily unreachable.
    }
  }

  Future<void> authenticate(String route, Map<String, Object?> body) async {
    final version = _beginSessionChange();
    final result = await _send('POST', route, body: body, auth: false);
    if (version != _sessionVersion) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi');
    }
    await _acceptTokens(result as Map<String, dynamic>);
    if (version != _sessionVersion) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi');
    }
  }

  Future<void> registerAccount(Map<String, Object?> body) async {
    _beginSessionChange();
    final result = await _send(
      'POST',
      '/auth/register',
      body: body,
      auth: false,
    );
    final token = result is Map ? result['refreshToken'] : null;
    if (token is String && token.isNotEmpty) {
      // Account creation is complete. Revoke its unused session independently.
      unawaited(
        _send(
          'POST',
          '/auth/logout',
          body: {'refreshToken': token},
          auth: false,
        ).then<void>((_) {}).catchError((Object _) {}),
      );
    }
  }

  Future<void> logout() async {
    final token = _refreshToken;
    await clearSession();
    if (token != null) {
      await _send(
        'POST',
        '/auth/logout',
        body: {'refreshToken': token},
        auth: false,
      );
    }
  }

  Future<void> clearSession() async {
    _beginSessionChange();
    _accessToken = null;
    _refreshToken = null;
    userId = null;
    await _writeRefresh(null);
  }

  int _beginSessionChange() {
    _refreshing = null;
    _restoring = null;
    return ++_sessionVersion;
  }

  Future<void> _writeRefresh(String? token) {
    final write = _storageWrites
        .catchError((Object _) {})
        .then((_) => _storage.writeRefresh(token));
    _storageWrites = write;
    return write;
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) => _send('GET', path, query: query, auth: auth);
  Future<dynamic> post(
    String path,
    Map<String, Object?> body, {
    Map<String, String>? headers,
    bool auth = true,
  }) => _send('POST', path, body: body, headers: headers, auth: auth);
  Future<dynamic> put(String path, Map<String, Object?> body) =>
      _send('PUT', path, body: body);
  Future<dynamic> patch(String path) => _send('PATCH', path);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> uploadImage(String path, Uint8List bytes, String purpose) =>
      _send('POST', path, imageUpload: (bytes: bytes, purpose: purpose));

  Future<Uint8List> getImageBytes(String path) async =>
      await _send('GET', path, imageResponse: true) as Uint8List;

  Future<void> _acceptTokens(Map<String, dynamic> result) async {
    _accessToken = result['accessToken'] as String;
    _refreshToken = result['refreshToken'] as String;
    userId = (result['user'] as Map<String, dynamic>)['id'] as String;
    await _writeRefresh(_refreshToken);
  }

  Future<void> _refresh() async {
    final version = _sessionVersion;
    final token = _refreshToken;
    if (token == null) {
      throw const ApiException(401, 'Phiên đăng nhập đã hết hạn');
    }
    final result = await _send(
      'POST',
      '/auth/refresh',
      body: {'refreshToken': token},
      auth: false,
    );
    if (version == _sessionVersion) {
      await _acceptTokens(result as Map<String, dynamic>);
    }
  }

  Future<void> _refreshOnce() {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight;
    final future = _refresh();
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = true,
    bool retry = true,
    ({Uint8List bytes, String purpose})? imageUpload,
    bool imageResponse = false,
  }) async {
    final requestSessionVersion = _sessionVersion;
    final uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path',
    ).replace(queryParameters: query);
    final http.BaseRequest request;
    if (imageUpload != null) {
      request = http.MultipartRequest(method, uri)
        ..fields['purpose'] = imageUpload.purpose
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageUpload.bytes,
            filename: 'photo.jpg',
          ),
        );
    } else {
      final jsonRequest = http.Request(method, uri);
      if (body != null) {
        jsonRequest.headers['Content-Type'] = 'application/json';
        jsonRequest.body = jsonEncode(body);
      }
      request = jsonRequest;
    }
    request.headers['Accept'] = 'application/json';
    if (auth && _accessToken != null) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    if (headers != null) request.headers.addAll(headers);
    late final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(requestTimeout);
    } on http.ClientException {
      throw const ApiException(
        503,
        'Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại.',
      );
    } on TimeoutException {
      throw const ApiException(503, 'Kết nối quá lâu. Vui lòng thử lại.');
    }
    if (auth && requestSessionVersion != _sessionVersion) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi');
    }
    if (response.statusCode == 401 && auth && retry && _refreshToken != null) {
      final version = _sessionVersion;
      try {
        await _refreshOnce();
        if (version != _sessionVersion) {
          throw const ApiException(401, 'Phiên đăng nhập đã thay đổi');
        }
        return _send(
          method,
          path,
          body: body,
          query: query,
          headers: headers,
          auth: auth,
          retry: false,
          imageUpload: imageUpload,
          imageResponse: imageResponse,
        );
      } on ApiException catch (error) {
        if (version == _sessionVersion &&
            (error.status == 400 || error.status == 401)) {
          await clearSession();
        }
        rethrow;
      }
    }
    if (imageResponse &&
        response.statusCode >= 200 &&
        response.statusCode < 300) {
      return response.bodyBytes;
    }
    final dynamic decoded;
    try {
      decoded = response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException(
        response.statusCode < 400 ? 502 : response.statusCode,
        'Máy chủ tạm thời không khả dụng. Vui lòng thử lại.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded is Map<String, dynamic>
          ? decoded
          : const <String, dynamic>{};
      throw ApiException(
        response.statusCode,
        (error['message'] as String?) ??
            'Yêu cầu thất bại (${response.statusCode})',
        error['code'] as String?,
      );
    }
    return decoded;
  }
}

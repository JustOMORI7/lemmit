import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../utils/json.dart';
import 'api_exception.dart';

/// Thin, typed-at-the-boundary HTTP transport for the Lemmy v3 API.
///
/// The client never logs request bodies, authentication headers or responses.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  String? _baseUrl;
  String? _token;
  bool _closed = false;

  /// Called when a request carrying a session token is rejected with 401.
  void Function()? onUnauthorized;

  bool get isConfigured => _baseUrl != null;
  bool get hasToken => _token != null;

  void configure(String baseUrl) {
    _baseUrl = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
  }

  void setToken(String? token) {
    _token = (token == null || token.isEmpty) ? null : token;
  }

  Future<JsonMap> get(
    String path, {
    Map<String, Object?> query = const <String, Object?>{},
  }) {
    return _send('GET', path, query: query);
  }

  Future<JsonMap> post(
    String path, {
    Map<String, Object?> body = const <String, Object?>{},
  }) {
    return _send('POST', path, body: body);
  }

  Future<JsonMap> put(
    String path, {
    Map<String, Object?> body = const <String, Object?>{},
  }) {
    return _send('PUT', path, body: body);
  }

  /// Uploads an image to the instance's pictrs host
  /// (`POST {instance}/pictrs/image`, multipart field `images[]`) and returns
  /// its public URL. Newer pictrs replies include a ready-made `url`;
  /// older ones only return a file id, which we expand ourselves.
  Future<String> uploadImage({
    required Uint8List bytes,
    required String filename,
  }) async {
    final baseUrl = _baseUrl;
    if (baseUrl == null) {
      throw const ApiException(
        'No Lemmy instance is configured yet.',
        isNetworkError: true,
      );
    }
    if (_closed) {
      throw const ApiException('The API client was closed.');
    }
    final uri = Uri.parse('$baseUrl/pictrs/image');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..files.add(
        http.MultipartFile.fromBytes('images[]', bytes, filename: filename),
      );
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
      request.headers['Cookie'] = 'jwt=$_token';
    }
    http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request).timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException.network(TimeoutException('request timed out'));
    } on SocketException {
      throw ApiException.network(
        const SocketException('could not reach instance'),
      );
    } on http.ClientException catch (error) {
      throw ApiException.network(error);
    } on HandshakeException {
      throw const ApiException(
        'A secure connection to the instance could not be established.',
        isNetworkError: true,
      );
    }
    final response = await http.Response.fromStream(streamed);
    final decoded = _decode(response);
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      final url = parsePictrsUploadResponse(response.body, baseUrl);
      if (url == null || url.isEmpty) {
        throw const ApiException(
          'The instance did not return an image URL.',
          statusCode: 502,
        );
      }
      return url;
    }
    if (status == 401) {
      final hadToken = _token != null;
      _token = null;
      if (hadToken) onUnauthorized?.call();
      throw const ApiException(
        'Your session has expired. Please sign in again.',
        statusCode: 401,
        isUnauthorized: true,
      );
    }
    final message = _errorMessage(decoded) ?? _defaultMessage(status);
    throw ApiException(message, statusCode: status);
  }

  /// Extracts the public image URL from a pictrs upload response body.
  /// Pure and static so it can be unit-tested without a network.
  static String? parsePictrsUploadResponse(String body, String instanceBase) {
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final url = decoded['url'];
    if (url is String && url.trim().isNotEmpty) return url.trim();
    final imageUrl = decoded['image_url'];
    if (imageUrl is String && imageUrl.trim().isNotEmpty) {
      return imageUrl.trim();
    }
    final files = decoded['files'];
    if (files is List && files.isNotEmpty) {
      final first = files.first;
      if (first is Map) {
        final fileUrl = first['url'];
        if (fileUrl is String && fileUrl.trim().isNotEmpty) {
          return fileUrl.trim();
        }
        final file = first['file'];
        if (file is String && file.trim().isNotEmpty) {
          final base = instanceBase.endsWith('/')
              ? instanceBase.substring(0, instanceBase.length - 1)
              : instanceBase;
          return '$base/pictrs/image/${file.trim()}';
        }
      }
    }
    return null;
  }

  Future<JsonMap> _send(
    String method,
    String path, {
    Map<String, Object?> query = const <String, Object?>{},
    Map<String, Object?> body = const <String, Object?>{},
  }) async {
    final baseUrl = _baseUrl;
    if (baseUrl == null) {
      throw const ApiException(
        'No Lemmy instance is configured yet.',
        isNetworkError: true,
      );
    }
    if (_closed) {
      throw const ApiException('The API client was closed.');
    }

    final uri = _buildUri(baseUrl, path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (method == 'POST' || method == 'PUT')
        'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (method == 'POST' || method == 'PUT') {
        request.body = jsonEncode(body);
      }
      final streamed =
          await _http.send(request).timeout(const Duration(seconds: 25));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException.network(TimeoutException('request timed out'));
    } on SocketException {
      throw ApiException.network(
        const SocketException('could not reach instance'),
      );
    } on http.ClientException catch (error) {
      throw ApiException.network(error);
    } on HandshakeException {
      throw const ApiException(
        'A secure connection to the instance could not be established.',
        isNetworkError: true,
      );
    }

    final decoded = _decode(response);
    final status = response.statusCode;

    if (status >= 200 && status < 300) {
      return decoded;
    }

    if (status == 401) {
      final hadToken = _token != null;
      _token = null;
      if (hadToken) onUnauthorized?.call();
      throw const ApiException(
        'Your session has expired. Please sign in again.',
        statusCode: 401,
        isUnauthorized: true,
      );
    }

    final message = _errorMessage(decoded) ?? _defaultMessage(status);
    throw ApiException(message, statusCode: status);
  }

  JsonMap _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic>
          ? decoded
          : const <String, dynamic>{};
    } on FormatException {
      return const <String, dynamic>{};
    }
  }

  String? _errorMessage(JsonMap json) {
    final error = json['error'];
    final message = jsonString(error);
    if (message == null || message.trim().isEmpty) return null;
    return message.trim();
  }

  String _defaultMessage(int status) {
    if (status == 403) {
      return 'This instance did not allow that action.';
    }
    if (status == 404) {
      return 'The instance does not expose this Lemmy API endpoint. It may be running an unsupported version.';
    }
    if (status == 429) {
      return 'The instance is rate limiting requests. Wait a moment and try again.';
    }
    if (status >= 500) {
      return 'The Lemmy instance had a server error. Try again later.';
    }
    return 'The instance rejected the request (HTTP $status).';
  }

  Uri _buildUri(
    String baseUrl,
    String path,
    Map<String, Object?> query,
  ) {
    final uri = Uri.parse('$baseUrl$path');
    final params = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        for (final item in value) {
          if (item != null) params.addAll({key: '$item'});
        }
        return;
      }
      params[key] = '$value';
    });
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  void close() {
    _closed = true;
    _http.close();
  }
}

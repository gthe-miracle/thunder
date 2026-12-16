// ---------------------------------------------------------------------------
// ApiClient
//
// Thunder does not ship an HTTP client: the host app owns one and adds
// Thunder.middleware to its middleware chain. This is a minimal reference
// implementation on top of package:http.
// ---------------------------------------------------------------------------

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:thunder/thunder.dart';

/// Sends requests relative to a base [Uri] through a middleware chain.
class ApiClient({
  required Uri uri,
  Iterable<ApiClientMiddleware> middlewares = const <ApiClientMiddleware>[],
  http.Client? client,
}) {
  /// Creates a client for [uri]; [middlewares] run in order, outermost first.
  this
    : _baseUri = uri,
      _handler = ApiClientMiddlewareWrapper.merge([...middlewares])
          .call(_httpHandler(client ?? http.Client()));

  final Uri _baseUri;
  final ApiClientHandler _handler;

  /// Sends a GET request.
  Future<ApiClientResponse> get(String path, {Map<String, String>? headers}) =>
      send('GET', path, headers: headers);

  /// Sends a POST request with a JSON [body].
  Future<ApiClientResponse> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => send('POST', path, body: body, headers: headers);

  /// Sends a PUT request with a JSON [body].
  Future<ApiClientResponse> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => send('PUT', path, body: body, headers: headers);

  /// Sends a PATCH request with a JSON [body].
  Future<ApiClientResponse> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => send('PATCH', path, body: body, headers: headers);

  /// Sends a DELETE request.
  Future<ApiClientResponse> delete(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => send('DELETE', path, body: body, headers: headers);

  /// Sends [method] to [path], which may also be an absolute URL.
  Future<ApiClientResponse> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    final request = http.Request(method, _baseUri.resolve(path))
      ..headers['Accept'] = 'application/json'
      ..headers.addAll(headers ?? const <String, String>{});
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..body = jsonEncode(body);
    }
    return _handler(ApiClientRequest(request), <String, Object?>{});
  }

  /// Sends a `multipart/form-data` POST with [fields] and [files].
  Future<ApiClientResponse> upload(
    String path, {
    Map<String, String> fields = const <String, String>{},
    List<http.MultipartFile> files = const <http.MultipartFile>[],
  }) {
    final request = http.MultipartRequest('POST', _baseUri.resolve(path))
      ..fields.addAll(fields)
      ..files.addAll(files);
    return _handler(ApiClientRequest(request), <String, Object?>{});
  }
}

/// A failed request. [statusCode] is 0 when no response arrived.
final class const ApiClientError({
  @override required final int statusCode,
  @override required final String code,
  @override required final String message,
  @override final Object? error,
  @override final Object? data,
}) extends ApiClientException {
  /// Creates an error for a request that failed with [statusCode].
  this;
}

/// The innermost handler: sends the request and decodes the response body.
ApiClientHandler _httpHandler(http.Client client) => (request, _) async {
  final http.StreamedResponse response;
  final Uint8List bytes;
  try {
    response = await client.send(request);
    bytes = await response.stream.toBytes();
  } on Object catch (error) {
    throw ApiClientError(
      statusCode: 0,
      code: 'network_error',
      message: 'The request failed before a response arrived.',
      error: error,
    );
  }

  final body = _decodeBody(bytes, response.headers['content-type'] ?? '');
  if (response.statusCode >= 400) {
    throw ApiClientError(
      statusCode: response.statusCode,
      code: 'http_${response.statusCode}',
      message: 'The server responded with ${response.statusCode}.',
      data: body,
    );
  }

  return ApiClientResponse.json(
    body,
    statusCode: response.statusCode,
    headers: response.headers,
    contentLength: bytes.length,
    persistentConnection: response.persistentConnection,
    request: request,
  );
};

/// JSON becomes a `Map`/`List`, text-like bodies a `String`, anything else
/// stays raw bytes.
Object? _decodeBody(Uint8List bytes, String contentType) {
  if (bytes.isEmpty) return null;
  if (contentType.contains('json')) return jsonDecode(utf8.decode(bytes));
  if (contentType.startsWith('text/') || contentType.contains('xml')) {
    return utf8.decode(bytes, allowMalformed: true);
  }
  return bytes;
}

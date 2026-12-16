import 'dart:convert';

import 'package:http/http.dart';

import 'middleware_extensions.dart';
import 'object_extension.dart';

/// Headers left out of the export. curl computes `content-length` and
/// `host` from the body and URL, and a copied `content-length` would not
/// match the pretty-printed body. Cookies are not copied.
const _skippedHeaders = {'content-length', 'host', 'cookie'};

/// Extension on [ApiClientRequest] to convert to a curl command string.
///
/// All headers are copied except `Content-Length`, `Host` and `Cookie`. A
/// JSON body is pretty-printed, which changes its size, so curl computes
/// `Content-Length` from it; any other body is sent exactly as it was.
/// Multipart fields become `--form-string` arguments, and each file becomes
/// a `-F 'field=@filename'` placeholder to point at a local file.
///
/// Example:
/// ```shell
/// curl -X 'GET' \
/// 	 'https://jsonplaceholder.typicode.com/posts?test=1'
/// ```
extension CurlExtension on ApiClientRequest {
  /// Converts the request to a curl command string.
  ///
  /// When [addBacktick] is true, the command is wrapped in a Markdown
  /// `shell` code fence.
  String toCurlString({required bool addBacktick}) {
    final BaseRequest request = this;
    final curl = StringBuffer('curl -X ${_quote(method)}')
      ..write(' \\\n\t ${_quote(url.toString())}');

    void arg(String flag, String value) =>
        curl.write(' \\\n\t  $flag ${_quote(value)}');

    // Copy headers, except those curl has to compute itself.
    headers.forEach((name, value) {
      final key = name.toLowerCase();
      // curl writes its own multipart boundary into Content-Type.
      final skip =
          _skippedHeaders.contains(key) ||
          (request is MultipartRequest && key == 'content-type');

      if (!skip) arg('-H', '$name: $value');
    });

    switch (request) {
      // --data-raw sends the text as is; -d would read a leading `@` as a
      // file name.
      case Request(:final body) when body.isNotEmpty:
        arg('--data-raw', _exportBody(body));
      // --form-string keeps a leading `@` or `<` in a value literal. The
      // file bytes are already consumed, so `@filename` is a path to replace.
      case MultipartRequest(:final fields, :final files):
        fields.forEach((k, v) => arg('--form-string', '$k=$v'));
        for (final file in files) {
          arg('-F', '${file.field}=@${file.filename ?? file.field}');
        }
    }

    return addBacktick ? '```shell\n$curl\n```' : curl.toString();
  }
}

/// Returns [body] pretty-printed when it is JSON, otherwise unchanged, so a
/// form-urlencoded or plain-text body is exported as it was sent.
String _exportBody(String body) {
  try {
    final Object? json = jsonDecode(body);
    return json.prettyJson;
  } on FormatException {
    return body;
  }
}

/// Wraps [value] in single quotes, escaping any it contains, for a POSIX
/// shell.
String _quote(String value) => "'${value.replaceAll("'", r"'\''")}'";

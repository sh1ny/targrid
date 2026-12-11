import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../domain/semver.dart';

/// Looks up only the public stable release tag, never release notes or assets.
final class GitHubReleaseClient {
  /// Uses a fresh credential-free connection for each request.
  GitHubReleaseClient({http.Client Function()? openClient})
    : _openClient = openClient ?? _directClient;

  static final _latest = Uri.https(
    'api.github.com',
    '/repos/sh1ny/targrid/releases/latest',
  );
  static const _cap = 256 * 1024;
  static const _deadline = Duration(seconds: 10);
  final http.Client Function() _openClient;

  static http.Client _directClient() => IOClient(
    HttpClient()
      ..autoUncompress = false
      ..findProxy = (_) => 'DIRECT',
  );

  /// Returns a verified stable tag, or null on cancellation or lookup failure.
  Future<String?> latestTag(Future<void> cancelled) async {
    final client = _openClient();
    final abort = Completer<void>();
    StreamIterator<List<int>>? stream;
    final request =
        http.AbortableRequest('GET', _latest, abortTrigger: abort.future)
          ..followRedirects = false
          ..persistentConnection = false
          ..headers.addAll(const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Targrid',
            'X-GitHub-Api-Version': '2026-03-10',
            'Accept-Encoding': 'identity',
          });

    Future<String?> read() async {
      final response = await client.send(request);
      if (abort.isCompleted ||
          response.statusCode != 200 ||
          (response.contentLength ?? 0) > _cap) {
        unawaited(
          response.stream.listen(null, onError: (Object _) {}).cancel(),
        );
        return null;
      }
      final chunks = stream = StreamIterator(response.stream);
      final bytes = BytesBuilder(copy: false);
      while (await chunks.moveNext()) {
        final chunk = chunks.current;
        if (chunk.length > _cap - bytes.length) return null;
        bytes.add(chunk);
      }
      final Object? doc = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (doc
          case {
            'draft': false,
            'prerelease': false,
            'tag_name': final String tag,
          }
          when SemVer.tryParseStableTag(tag) != null) {
        return tag;
      }
      return null;
    }

    try {
      return await Future.any<String?>([read(), cancelled.then((_) => null)])
          .timeout(_deadline, onTimeout: () => null);
    } on http.ClientException {
      return null;
    } on IOException {
      return null;
    } on FormatException {
      return null;
    } finally {
      abort.complete();
      client.close();
      unawaited(stream?.cancel());
    }
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:targrid/data/github_release_client.dart';
import 'package:test/test.dart';

class _Client extends http.BaseClient {
  _Client(this.respond);

  final Future<http.StreamedResponse> Function() respond;
  final requests = <http.BaseRequest>[];
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    expect(await request.finalize().toBytes(), isEmpty);
    return respond();
  }

  @override
  void close() => closed = true;
}

http.StreamedResponse _response(String body, {int status = 200, int? length}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      status,
      contentLength: length,
    );

String _release(Object tag, {bool draft = false, bool beta = false}) =>
    jsonEncode({
      'tag_name': tag,
      'draft': draft,
      'prerelease': beta,
      'html_url': 'https://example.com/installer.exe',
      'body': 'These notes must not be used',
    });

void main() {
  test('Sends only the fixed credential-free metadata GET', () async {
    final client = _Client(() async => _response(_release('v1.2.3')));
    final source = GitHubReleaseClient(openClient: () => client);
    expect(await source.latestTag(Completer<void>().future), 'v1.2.3');
    final request = client.requests.single;
    expect(
      request.url.toString(),
      'https://api.github.com/repos/sh1ny/targrid/releases/latest',
    );
    expect(request.method, 'GET');
    expect(request.followRedirects, isFalse);
    expect(request.persistentConnection, isFalse);
    expect(
      request.headers.map((key, value) => MapEntry(key.toLowerCase(), value)),
      {
        'accept': 'application/vnd.github+json',
        'user-agent': 'Targrid',
        'x-github-api-version': '2026-03-10',
        'accept-encoding': 'identity',
      },
    );
    expect(client.closed, isTrue);
  });

  test('Remote URLs are ignored and noncanonical tags are rejected', () async {
    for (final tag in [
      'v1.0.0/../installer.exe',
      'v1.0.0?download=1',
      'v1.0.0-beta.1',
      'v1.0.0+build',
      'v01.0.0',
      'v1.0.0\n',
      'v9223372036854775808.0.0',
    ]) {
      final client = _Client(() async => _response(_release(tag)));
      expect(
        await GitHubReleaseClient(openClient: () => client)
            .latestTag(Completer<void>().future),
        isNull,
        reason: tag,
      );
      expect(client.requests, hasLength(1));
    }
  });

  test('Rejects bad responses without another request', () async {
    for (final response in <Future<http.StreamedResponse> Function()>[
      for (final code in [302, 403, 429, 500])
        () async => _response('', status: code),
      () async => _response('{'),
      () async => _response(_release(12)),
      () async => _response(_release('v1.0.0', draft: true)),
      () async => _response(_release('v1.0.0', beta: true)),
      () async => _response(_release('v1.0.0'), length: 262145),
      () async => _response(' ' * 262145),
      () async => throw http.ClientException('offline'),
    ]) {
      final client = _Client(response);
      expect(
        await GitHubReleaseClient(openClient: () => client)
            .latestTag(Completer<void>().future),
        isNull,
      );
      expect(client.requests, hasLength(1));
      expect(client.closed, isTrue);
    }
  });

  test('The whole-request deadline aborts a pending body', () {
    fakeAsync((clock) {
      var bodyCancelled = false;
      final body = StreamController<List<int>>(
        onCancel: () {
          bodyCancelled = true;
        },
      );
      final client = _Client(
        () async => http.StreamedResponse(body.stream, 200),
      );
      String? result = 'pending';
      unawaited(
        GitHubReleaseClient(openClient: () => client)
            .latestTag(Completer<void>().future)
            .then((tag) {
              result = tag;
            }),
      );
      clock.flushMicrotasks();
      expect(result, 'pending');
      clock.elapse(const Duration(seconds: 10));
      expect(result, isNull);
      expect(bodyCancelled, isTrue);
      expect(client.closed, isTrue);
      unawaited(body.close());
    });
  });
}

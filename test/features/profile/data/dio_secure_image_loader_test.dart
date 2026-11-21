import 'dart:typed_data';

import 'package:car_rental_mobile/src/features/profile/data/dio_secure_image_loader.dart';
import 'package:car_rental_mobile/src/features/profile/domain/secure_image_loader.dart';
import 'package:car_rental_mobile/src/network/dio_factory.dart';
import 'package:car_rental_mobile/src/network/session_tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_http.dart';

class _Refresher implements TokenRefresher {
  _Refresher(this.onRefresh);

  final Future<SessionTokens> Function(String refreshToken) onRefresh;
  int calls = 0;

  @override
  Future<SessionTokens> refresh(String refreshToken) {
    calls++;
    return onRefresh(refreshToken);
  }
}

ResponseBody _image(int status, {String type = 'image/png'}) {
  return ResponseBody.fromBytes(
    Uint8List.fromList([1, 2, 3, 4]),
    status,
    headers: {
      Headers.contentTypeHeader: [type],
    },
  );
}

class _Harness {
  _Harness({
    required FakeHandler authorizedHandler,
    FakeHandler? plainHandler,
    SessionTokens? tokens,
    _Refresher? refresher,
    this.cleartext = true,
  }) : store = MemoryTokenStore(tokens ?? tokensOf('a1', 'r1')),
       refresher =
           refresher ?? _Refresher((_) async => throw StateError('unused')) {
    authorizedAdapter = FakeAdapter(authorizedHandler);
    plainAdapter = FakeAdapter(
      plainHandler ?? (_) async => throw StateError('plain unused'),
    );
    final authorized = createAuthorizedDio(
      baseUri: base,
      store: store,
      refresher: this.refresher,
      signedOut: SignedOutSignal(),
      now: () => testNow,
    )..httpClientAdapter = authorizedAdapter;
    final plain = createDio(baseUri: base)..httpClientAdapter = plainAdapter;
    loader = DioSecureImageLoader(
      authorized: authorized,
      plain: plain,
      apiBase: base,
      allowCleartext: cleartext,
    );
  }

  static final base = Uri.parse('http://api.test:8082');

  final MemoryTokenStore store;
  final _Refresher refresher;
  final bool cleartext;
  late final FakeAdapter authorizedAdapter;
  late final FakeAdapter plainAdapter;
  late final DioSecureImageLoader loader;
}

Future<Object?> _errorOf(Future<Object?> call) async {
  try {
    await call;
    return null;
  } on SecureImageException catch (error) {
    return error;
  }
}

void main() {
  group('D-34 DioSecureImageLoader', () {
    test('a relative files URL is fetched with the bearer token', () async {
      final h = _Harness(authorizedHandler: (_) async => _image(200));

      final bytes = await h.loader.load('/api/v1/files/avatars/abc.png');

      expect(bytes, [1, 2, 3, 4]);
      final request = h.authorizedAdapter.requests.single;
      expect(
        request.uri.toString(),
        'http://api.test:8082/api/v1/files/avatars/abc.png',
      );
      expect(request.headers['Authorization'], 'Bearer a1');
      expect(request.headers['Accept'], 'image/*');
      expect(h.plainAdapter.requests, isEmpty);
    });

    test(
      'an absolute URL on the API origin gets the bearer token too',
      () async {
        final h = _Harness(authorizedHandler: (_) async => _image(200));

        await h.loader.load(
          'http://api.test:8082/api/v1/files/damage-photos/p-1.jpg',
        );

        expect(
          h.authorizedAdapter.requests.single.headers['Authorization'],
          'Bearer a1',
        );
      },
    );

    test('a foreign origin never receives the bearer token', () async {
      final h = _Harness(
        authorizedHandler: (_) async => throw StateError('authorized unused'),
        plainHandler: (_) async => _image(200),
      );

      await h.loader.load('https://r2.example.com/avatars/abc.png?sig=1');

      expect(h.authorizedAdapter.requests, isEmpty);
      final request = h.plainAdapter.requests.single;
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(request.uri.host, 'r2.example.com');
      expect(request.uri.queryParameters['sig'], '1');
    });

    test('a look-alike host and another port are foreign origins', () async {
      final h = _Harness(
        authorizedHandler: (_) async => throw StateError('authorized unused'),
        plainHandler: (_) async => _image(200),
      );

      await h.loader.load('http://api.test:9999/api/v1/files/avatars/a.png');
      await h.loader.load('http://api.test.evil.test:8082/api/v1/files/a.png');

      expect(h.authorizedAdapter.requests, isEmpty);
      for (final request in h.plainAdapter.requests) {
        expect(request.headers.containsKey('Authorization'), isFalse);
      }
    });

    test('a same-origin URL outside /api/v1/files/ gets no bearer', () async {
      final h = _Harness(
        authorizedHandler: (_) async => throw StateError('authorized unused'),
        plainHandler: (_) async => _image(200),
      );

      await h.loader.load('/static/logo.png');

      expect(
        h.plainAdapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test(
      'AUT-03 a 401 refreshes once and retries once without looping',
      () async {
        var served = 0;
        final h = _Harness(
          authorizedHandler: (options) async {
            served++;
            return options.headers['Authorization'] == 'Bearer a2'
                ? _image(200)
                : problemBody(401, 'AUTHENTICATION_FAILED');
          },
          refresher: _Refresher((_) async => tokensOf('a2', 'r2')),
        );

        final bytes = await h.loader.load('/api/v1/files/avatars/abc.png');

        expect(bytes, [1, 2, 3, 4]);
        expect(h.refresher.calls, 1);
        expect(served, 2);
      },
    );

    test(
      'a 401 after the retry fails the image without a third request',
      () async {
        var served = 0;
        final h = _Harness(
          authorizedHandler: (_) async {
            served++;
            return problemBody(401, 'AUTHENTICATION_FAILED');
          },
          refresher: _Refresher((_) async => tokensOf('a2', 'r2')),
        );

        final error = await _errorOf(
          h.loader.load('/api/v1/files/avatars/abc.png'),
        );

        expect(error, isA<SecureImageException>());
        expect((error! as SecureImageException).statusCode, 401);
        expect(served, 2);
        expect(h.refresher.calls, 1);
      },
    );

    test('a 404 and a non-image answer both fail the image', () async {
      final missing = _Harness(
        authorizedHandler: (_) async => problemBody(404, 'FILE_NOT_FOUND'),
      );
      final html = _Harness(
        authorizedHandler: (_) async => _image(200, type: 'text/html'),
      );

      expect(
        (await _errorOf(missing.loader.load('/api/v1/files/avatars/x.png')))!
            .toString(),
        contains('404'),
      );
      expect(
        await _errorOf(html.loader.load('/api/v1/files/avatars/x.png')),
        isA<SecureImageException>(),
      );
    });

    test('a declared length over the cap fails the image', () async {
      final h = _Harness(
        authorizedHandler: (_) async => ResponseBody.fromBytes(
          Uint8List.fromList([1, 2, 3]),
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
            Headers.contentLengthHeader: ['${maxImageBytes + 1}'],
          },
        ),
      );

      expect(
        await _errorOf(h.loader.load('/api/v1/files/avatars/big.png')),
        isA<SecureImageException>(),
      );
    });

    test('a stream that runs past the cap fails the image', () async {
      final chunk = Uint8List(4 * 1024 * 1024);
      final h = _Harness(
        authorizedHandler: (_) async => ResponseBody(
          Stream.fromIterable([for (var i = 0; i < 6; i++) chunk]),
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        ),
      );

      expect(
        await _errorOf(h.loader.load('/api/v1/files/avatars/big.png')),
        isA<SecureImageException>(),
      );
    });

    test('an image exactly at the cap loads', () async {
      final h = _Harness(
        authorizedHandler: (_) async => ResponseBody.fromBytes(
          Uint8List(maxImageBytes),
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        ),
      );

      final bytes = await h.loader.load('/api/v1/files/avatars/ok.png');

      expect(bytes.length, maxImageBytes);
    });

    test('cleartext http is refused when it is not allowed', () async {
      final h = _Harness(
        authorizedHandler: (_) async => _image(200),
        cleartext: false,
      );

      expect(
        await _errorOf(h.loader.load('/api/v1/files/avatars/abc.png')),
        isA<SecureImageException>(),
      );
      expect(h.authorizedAdapter.requests, isEmpty);
    });

    test('a data or file URL is refused', () async {
      final h = _Harness(authorizedHandler: (_) async => _image(200));

      expect(
        await _errorOf(h.loader.load('file:///etc/passwd')),
        isA<SecureImageException>(),
      );
      expect(
        await _errorOf(h.loader.load('data:image/png;base64,AAAA')),
        isA<SecureImageException>(),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_kasir/app/api/pos_api.dart';

http.Response reply(
  int status, {
  Object? data,
  String? code,
  String message = 'x',
  Map<String, Object?>? errors,
}) => http.Response(
  jsonEncode({
    'message': message,
    'data': data,
    'status': status,
    'code': ?code,
    'errors': ?errors,
  }),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

PosApi apiWith(MockClientHandler handler) =>
    PosApi(MockClient(handler), baseUrl: 'http://server');

Matcher failure<T extends ApiFailure>(String message) =>
    throwsA(isA<T>().having((e) => e.message, 'message', message));

const revokedText = 'Lisensi ini sudah dicabut. Hubungi owner.';
const networkText =
    'Tidak bisa terhubung ke server. Cek koneksi internet lalu coba lagi.';
const serverText = 'Server sedang bermasalah. Coba lagi nanti.';

void main() {
  test('verifyLicense parses data and sends license_key', () async {
    late http.Request sent;
    final api = apiWith((request) async {
      sent = request;
      return reply(
        200,
        data: {
          'branch_id': 'b1',
          'branch_name': 'Cabang Café',
          'umkm_name': 'UMKM',
          'expires_at': '2027-01-01',
          'sync_token': 'jwt',
        },
      );
    });

    final license = await api.verifyLicense('POS1.a.b');

    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://server/api/v1/licenses/verify');
    expect(sent.headers['content-type'], startsWith('application/json'));
    expect(sent.headers.containsKey('authorization'), isFalse);
    expect(jsonDecode(sent.body), {'license_key': 'POS1.a.b'});
    expect(license.branchId, 'b1');
    expect(license.branchName, 'Cabang Café');
    expect(license.umkmName, 'UMKM');
    expect(license.expiresAt, '2027-01-01');
    expect(license.syncToken, 'jwt');
  });

  test('verify errors map by code: LICENSE_INVALID, LICENSE_REVOKED, '
      'LICENSE_EXPIRED, BRANCH_INACTIVE', () async {
    Future<VerifiedLicense> verify(int status, String code) =>
        apiWith((_) async => reply(status, code: code)).verifyLicense('k');

    await expectLater(
      verify(422, 'LICENSE_INVALID'),
      failure<LicenseInvalid>(
        'License key tidak valid. Cek lagi key dari owner.',
      ),
    );
    await expectLater(
      verify(403, 'LICENSE_REVOKED'),
      failure<LicenseRevoked>(revokedText),
    );
    await expectLater(
      verify(403, 'LICENSE_EXPIRED'),
      failure<LicenseExpired>(
        'Lisensi ini sudah habis. Minta key baru ke owner.',
      ),
    );
    await expectLater(
      verify(403, 'BRANCH_INACTIVE'),
      failure<BranchInactive>(
        'Cabang atau usaha ini sedang nonaktif. Hubungi owner.',
      ),
    );
  });

  test('pushSync sends Bearer token and parses accepted, rejected, '
      'synced_at', () async {
    late http.Request sent;
    final api = apiWith((request) async {
      sent = request;
      return reply(
        200,
        data: {
          'accepted': {
            'categories': 1,
            'products': 2,
            'transactions': 3,
            'expenses': 0,
          },
          'rejected': [
            {
              'entity': 'transactions',
              'id': 't1',
              'code': 'VALIDATION_FAILED',
              'errors': {
                'items[0].qty': ['Must be at least 1 characters', 'lain'],
              },
            },
            {'entity': 'products', 'id': 'p1', 'code': 'CONFLICT'},
          ],
          'synced_at': '2026-12-11T13:00:00Z',
        },
      );
    });

    final response = await api.pushSync('tok', {'device_id': 'd1'});

    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://server/api/v1/sync');
    expect(sent.headers['authorization'], 'Bearer tok');
    expect(jsonDecode(sent.body), {'device_id': 'd1'});
    expect(response.accepted, {
      'categories': 1,
      'products': 2,
      'transactions': 3,
      'expenses': 0,
    });
    expect(response.syncedAt, DateTime.utc(2026, 12, 11, 13));
    final [first, second] = response.rejected;
    expect(first.entity, 'transactions');
    expect(first.id, 't1');
    expect(first.code, 'VALIDATION_FAILED');
    expect(first.message, 'Must be at least 1 characters');
    expect(second.entity, 'products');
    expect(second.message, isNull);
  });

  test('pushSync maps 401, 403 LICENSE_REVOKED, 413, 400, 422, 500', () async {
    Future<SyncResponse> push(int status, [String? code]) =>
        apiWith((_) async => reply(status, code: code, message: 'pesan server'))
            .pushSync('tok', {});

    await expectLater(
      push(401, 'UNAUTHENTICATED'),
      failure<Unauthorized>(
        'Token sync tidak berlaku lagi. Masukkan license key baru.',
      ),
    );
    await expectLater(
      push(403, 'LICENSE_REVOKED'),
      failure<LicenseRevoked>(revokedText),
    );
    await expectLater(
      push(413, 'PAYLOAD_TOO_LARGE'),
      failure<PayloadTooLarge>('Data terlalu besar untuk sekali kirim.'),
    );
    for (final (status, code) in [
      (400, 'BAD_REQUEST'),
      (422, 'VALIDATION_FAILED'),
      (403, 'FORBIDDEN'),
    ]) {
      await expectLater(
        push(status, code),
        throwsA(
          isA<RequestRejected>()
              .having((e) => e.status, 'status', status)
              .having((e) => e.serverMessage, 'server', 'pesan server')
              .having(
                (e) => e.message,
                'message',
                'Server menolak data (kode $status). '
                    'Perbarui aplikasi lalu coba lagi.',
              ),
        ),
      );
    }
    await expectLater(
      push(500, 'INTERNAL_ERROR'),
      failure<ServerFailure>(serverText),
    );
  });

  test('socket error and timeout map to NetworkFailure', () async {
    for (final error in [
      const SocketException('down'),
      http.ClientException('closed'),
      const HandshakeException('tls'),
    ]) {
      await expectLater(
        apiWith((_) async => throw error).verifyLicense('k'),
        failure<NetworkFailure>(networkText),
      );
    }
    final slow = PosApi(
      MockClient((_) => Completer<http.Response>().future),
      baseUrl: 'http://server',
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(
      slow.pushSync('tok', {}),
      failure<NetworkFailure>(networkText),
    );
  });

  test('non-JSON body maps to ServerFailure', () async {
    for (final response in [
      http.Response('<html>Bad Gateway</html>', 502),
      http.Response('<html>Login Wi-Fi</html>', 200),
      http.Response('<html>Not Found</html>', 404),
      reply(200, data: {'branch_id': 1}),
      reply(200),
    ]) {
      await expectLater(
        apiWith((_) async => response).verifyLicense('k'),
        failure<ServerFailure>(serverText),
      );
    }
    await expectLater(
      apiWith((_) async => reply(200, data: {})).pushSync('tok', {}),
      failure<ServerFailure>(serverText),
    );
  });

  test(
    'release build rejects a non-https base url without a request',
    () async {
      var requests = 0;
      PosApi release(String baseUrl) => PosApi(
        MockClient((_) async {
          requests++;
          return reply(200);
        }),
        baseUrl: baseUrl,
        requireHttps: true,
      );
      const text =
          'Alamat server tidak aman. Aplikasi ini hanya bisa terhubung lewat '
          'https.';

      for (final url in ['http://server', 'HTTP://server', 'server:8080']) {
        await expectLater(
          release(url).verifyLicense('k'),
          failure<InsecureServer>(text),
        );
        await expectLater(
          release(url).pushSync('token', {}),
          failure<InsecureServer>(text),
        );
      }
      expect(requests, 0);
    },
  );

  test('release build sends to https, debug build sends to http', () async {
    final sent = <String>[];
    for (final (url, requireHttps) in [
      ('https://server', true),
      ('HTTPS://server', true),
      ('http://server', false),
    ]) {
      final api = PosApi(
        MockClient((request) async {
          sent.add(request.url.scheme);
          return reply(422, code: 'LICENSE_INVALID');
        }),
        baseUrl: url,
        requireHttps: requireHttps,
      );
      await expectLater(api.verifyLicense('k'), throwsA(isA<LicenseInvalid>()));
    }
    expect(sent, ['https', 'https', 'http']);
  });

  test('empty base url throws NoServerConfigured without a request', () async {
    var requests = 0;
    final api = PosApi(
      MockClient((_) async {
        requests++;
        return reply(200);
      }),
      baseUrl: '',
    );
    const text = 'Alamat server belum diatur di aplikasi ini.';

    await expectLater(
      api.verifyLicense('k'),
      failure<NoServerConfigured>(text),
    );
    await expectLater(
      api.pushSync('tok', {}),
      failure<NoServerConfigured>(text),
    );
    expect(requests, 0);
  });

  test('providers build the API and close the client on dispose', () {
    var closed = false;
    final container = ProviderContainer();
    // http.Client() di dalam zona ini mengembalikan spy.
    http.runWithClient(
      () => container.read(posApiProvider),
      () => _CloseSpy(() => closed = true),
    );
    container.dispose();
    expect(closed, isTrue);
  });
}

class _CloseSpy extends http.BaseClient {
  _CloseSpy(this.onClose);
  final void Function() onClose;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      throw UnimplementedError();

  @override
  void close() => onClose();
}

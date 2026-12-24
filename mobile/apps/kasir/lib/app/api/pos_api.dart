// Klien HTTP ke server (docs/API-CONTRACT.md §4.3 dan §9).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Diisi saat build: `--dart-define=API_BASE_URL=https://...`. Build debug tanpa
/// itu memakai backend lokal.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kDebugMode ? 'http://localhost:8080' : '',
);

class VerifiedLicense {
  const VerifiedLicense({
    required this.branchId,
    required this.branchName,
    required this.umkmName,
    required this.expiresAt,
    required this.syncToken,
  });

  final String branchId, branchName, umkmName, expiresAt, syncToken;
}

class SyncRejection {
  const SyncRejection({
    required this.entity,
    required this.id,
    required this.code,
    this.message,
  });

  final String entity, id, code;

  /// Pesan pertama di `errors`, bila server mengirimnya.
  final String? message;
}

class SyncResponse {
  const SyncResponse({
    required this.accepted,
    required this.rejected,
    required this.syncedAt,
  });

  final Map<String, int> accepted;
  final List<SyncRejection> rejected;
  final DateTime syncedAt;
}

/// Kegagalan panggilan server. [message] siap tampil di UI.
sealed class ApiFailure implements Exception {
  const ApiFailure();

  String get message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NoServerConfigured extends ApiFailure {
  const NoServerConfigured();

  @override
  String get message => 'Alamat server belum diatur di aplikasi ini.';
}

/// Build selain debug (release dan profile) menolak http: license key dan token sync tidak boleh terkirim
/// polos. Klien http Dart tidak tunduk pada usesCleartextTraffic Android.
final class InsecureServer extends ApiFailure {
  const InsecureServer();

  @override
  String get message =>
      'Alamat server tidak aman. Aplikasi ini hanya bisa terhubung lewat '
      'https.';
}

final class NetworkFailure extends ApiFailure {
  const NetworkFailure();

  @override
  String get message =>
      'Tidak bisa terhubung ke server. Cek koneksi internet lalu coba lagi.';
}

final class LicenseInvalid extends ApiFailure {
  const LicenseInvalid();

  @override
  String get message => 'License key tidak valid. Cek lagi key dari owner.';
}

final class LicenseRevoked extends ApiFailure {
  const LicenseRevoked();

  @override
  String get message => 'Lisensi ini sudah dicabut. Hubungi owner.';
}

final class LicenseExpired extends ApiFailure {
  const LicenseExpired();

  @override
  String get message => 'Lisensi ini sudah habis. Minta key baru ke owner.';
}

final class BranchInactive extends ApiFailure {
  const BranchInactive();

  @override
  String get message => 'Cabang atau usaha ini sedang nonaktif. Hubungi owner.';
}

final class Unauthorized extends ApiFailure {
  const Unauthorized();

  @override
  String get message =>
      'Token sync tidak berlaku lagi. Masukkan license key baru.';
}

final class PayloadTooLarge extends ApiFailure {
  const PayloadTooLarge();

  @override
  String get message => 'Data terlalu besar untuk sekali kirim.';
}

final class RequestRejected extends ApiFailure {
  const RequestRejected(this.status, this.serverMessage);

  final int status;
  final String serverMessage;

  @override
  String get message =>
      'Server menolak data (kode $status). Perbarui aplikasi lalu coba lagi.';
}

final class ServerFailure extends ApiFailure {
  const ServerFailure();

  @override
  String get message => 'Server sedang bermasalah. Coba lagi nanti.';
}

class PosApi {
  PosApi(
    this._client, {
    this.baseUrl = apiBaseUrl,
    this.timeout = const Duration(seconds: 30),
    this.requireHttps = !kDebugMode,
  });

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;
  final bool requireHttps;

  Future<VerifiedLicense> verifyLicense(String key) async {
    final data = await _post('/api/v1/licenses/verify', {'license_key': key});
    return switch (data) {
      {
        'branch_id': final String branchId,
        'branch_name': final String branchName,
        'umkm_name': final String umkmName,
        'expires_at': final String expiresAt,
        'sync_token': final String syncToken,
      } =>
        VerifiedLicense(
          branchId: branchId,
          branchName: branchName,
          umkmName: umkmName,
          expiresAt: expiresAt,
          syncToken: syncToken,
        ),
      _ => throw const ServerFailure(),
    };
  }

  Future<SyncResponse> pushSync(String token, Map<String, Object?> body) async {
    final data = await _post('/api/v1/sync', body, token: token);
    if (data case {
      'accepted': final Map<String, Object?> accepted,
      'rejected': final List<Object?> rejected,
      'synced_at': final String syncedAt,
    }) {
      final at = DateTime.tryParse(syncedAt);
      if (at != null) {
        return SyncResponse(
          accepted: {
            for (final MapEntry(:key, :value) in accepted.entries)
              key: value is int ? value : throw const ServerFailure(),
          },
          rejected: [for (final item in rejected) _rejection(item)],
          syncedAt: at,
        );
      }
    }
    throw const ServerFailure();
  }

  static SyncRejection _rejection(Object? item) {
    if (item case {
      'entity': final String entity,
      'id': final String id,
      'code': final String code,
    }) {
      String? message;
      if (item['errors'] case final Map<String, Object?> errors) {
        if (errors.values.firstOrNull case [final String first, ...]) {
          message = first;
        }
      }
      return SyncRejection(
        entity: entity,
        id: id,
        code: code,
        message: message,
      );
    }
    throw const ServerFailure();
  }

  /// `data` dari envelope sukses; kegagalan apa pun jadi [ApiFailure].
  Future<Object?> _post(
    String path,
    Map<String, Object?> body, {
    String? token,
  }) async {
    if (baseUrl.isEmpty) throw const NoServerConfigured();
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final url = Uri.parse('$base$path');
    if (requireHttps && !url.isScheme('https')) throw const InsecureServer();
    final encoded = jsonEncode(body);

    final http.Response response;
    try {
      response = await _client
          .post(
            url,
            headers: {
              'content-type': 'application/json',
              if (token != null) 'authorization': 'Bearer $token',
            },
            body: encoded,
          )
          .timeout(timeout);
    } on Exception {
      // SocketException, ClientException, TimeoutException, TLS.
      throw const NetworkFailure();
    }
    return _data(response);
  }

  static Object? _data(http.Response response) {
    final status = response.statusCode;
    // Sebelum membaca body: proxy bisa menjawab 401/413 dengan HTML.
    if (status == 401) throw const Unauthorized();
    if (status == 413) throw const PayloadTooLarge();
    if (status >= 500) throw const ServerFailure();

    final Object? envelope;
    try {
      envelope = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ServerFailure();
    }
    if (envelope is! Map<String, Object?>) throw const ServerFailure();
    if (status == 200) return envelope['data'];
    if (status < 400) throw const ServerFailure();

    throw switch (envelope['code']) {
      'LICENSE_INVALID' => const LicenseInvalid(),
      'LICENSE_REVOKED' => const LicenseRevoked(),
      'LICENSE_EXPIRED' => const LicenseExpired(),
      'BRANCH_INACTIVE' => const BranchInactive(),
      _ => RequestRejected(status, '${envelope['message'] ?? ''}'),
    };
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final posApiProvider = Provider<PosApi>(
  (ref) => PosApi(ref.watch(httpClientProvider)),
);

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class PmbApiException implements Exception {
  const PmbApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DownloadedPmbFile {
  const DownloadedPmbFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

abstract interface class PmbApi {
  Future<Map<String, dynamic>?> restoreSession();
  Future<Map<String, dynamic>> authenticate({
    required String email,
    required String password,
    String? name,
  });
  Future<void> logout();
  Future<Map<String, dynamic>?> currentPeriod();
  Future<List<Map<String, dynamic>>> periods();
  Future<List<Map<String, dynamic>>> tracks();
  Future<List<Map<String, dynamic>>> programs({String? search, int? trackId});
  Future<List<Map<String, dynamic>>> registrations();
  Future<List<Map<String, dynamic>>> notifications();
  Future<Map<String, dynamic>> saveRegistration(
    Map<String, dynamic> values, {
    int? registrationId,
  });
  Future<void> uploadDocument(
    int registrationId,
    String documentType,
    PlatformFile file,
  );
  Future<DownloadedPmbFile> downloadDocument(int documentId);
  Future<Map<String, dynamic>> submitRegistration(int registrationId);
  Future<List<Map<String, dynamic>>> adminRegistrations();
  Future<List<Map<String, dynamic>>> adminUsers();
  Future<Map<String, dynamic>> createAdminUser({
    required String name,
    required String email,
    required String password,
    required String role,
  });
  Future<Map<String, dynamic>> updateAdminUserRole(int userId, String role);
  Future<Map<String, dynamic>> updateRegistrationStatus(
    int registrationId,
    String status,
  );
  Future<Map<String, dynamic>> saveTrack(
    Map<String, dynamic> values, {
    int? trackId,
  });
  Future<void> deleteTrack(int trackId);
  Future<Map<String, dynamic>> saveProgram(
    Map<String, dynamic> values, {
    int? programId,
  });
  Future<void> deleteProgram(int programId);
  Future<Map<String, dynamic>> savePeriod(
    Map<String, dynamic> values, {
    int? periodId,
  });
}

class LaravelPmbApi implements PmbApi {
  LaravelPmbApi({
    String? baseUrl,
    http.Client? client,
    FlutterSecureStorage? secureStorage,
  }) : _baseUrl =
           (baseUrl ??
                   const String.fromEnvironment(
                     'PMB_API_URL',
                     defaultValue: '',
                   ))
               .trim()
               .replaceFirst(RegExp(r'/$'), ''),
       _client = client ?? http.Client(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final String _baseUrl;
  final http.Client _client;
  final FlutterSecureStorage _secureStorage;
  String? _token;

  @override
  Future<Map<String, dynamic>?> restoreSession() async {
    _token = await _secureStorage.read(key: 'pmb_access_token');
    if (_token == null) return null;
    try {
      final response = await _request('GET', '/me');
      return _asMap(response['user']);
    } on PmbApiException catch (error) {
      if (error.message.startsWith('Sesi berakhir')) {
        await _clearToken();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    final response = await _request(
      'POST',
      name == null ? '/auth/login' : '/auth/register',
      body: name == null
          ? {'email': email, 'password': password}
          : {
              'name': name,
              'email': email,
              'password': password,
              'password_confirmation': password,
            },
    );
    final token = response['token'];
    if (token is! String || token.isEmpty) {
      throw const PmbApiException('API tidak mengembalikan token autentikasi.');
    }
    _token = token;
    await _secureStorage.write(key: 'pmb_access_token', value: token);
    return _asMap(response['user']);
  }

  @override
  Future<void> logout() async {
    try {
      if (_token != null) await _request('POST', '/auth/logout');
    } finally {
      await _clearToken();
    }
  }

  @override
  Future<Map<String, dynamic>?> currentPeriod() async {
    final response = await _request('GET', '/registration-periods/current');
    final period = response['data'];
    return period == null ? null : _asMap(period);
  }

  @override
  Future<List<Map<String, dynamic>>> periods() async =>
      _rows(await _request('GET', '/registration-periods'));

  @override
  Future<List<Map<String, dynamic>>> tracks() async =>
      _rows(await _request('GET', '/admission-tracks'));

  @override
  Future<List<Map<String, dynamic>>> programs({
    String? search,
    int? trackId,
  }) async {
    final query = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (trackId != null) query['track_id'] = '$trackId';
    final uri = Uri.parse(
      '$_baseUrl/study-programs',
    ).replace(queryParameters: query.isEmpty ? null : query);
    return _rows(await _send('GET', uri));
  }

  @override
  Future<List<Map<String, dynamic>>> registrations() async =>
      _rows(await _request('GET', '/registrations'));

  @override
  Future<List<Map<String, dynamic>>> notifications() async =>
      _rows(await _request('GET', '/notifications'));

  @override
  Future<Map<String, dynamic>> saveRegistration(
    Map<String, dynamic> values, {
    int? registrationId,
  }) async => _asMap(
    (await _request(
      registrationId == null ? 'POST' : 'PATCH',
      registrationId == null
          ? '/registrations'
          : '/registrations/$registrationId',
      body: values,
    ))['data'],
  );

  @override
  Future<void> uploadDocument(
    int registrationId,
    String documentType,
    PlatformFile file,
  ) async {
    final uri = Uri.parse('$_baseUrl/registrations/$registrationId/documents');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer ${_requiredToken()}'
      ..fields['document_type'] = documentType;
    if (file.bytes case final bytes?) {
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: file.name),
      );
    } else if (file.path case final path?) {
      request.files.add(
        await http.MultipartFile.fromPath('file', path, filename: file.name),
      );
    } else {
      throw const PmbApiException('Berkas tidak dapat dibaca dari perangkat.');
    }
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401) await _clearToken();
      _decodeResponse(response);
    } on http.ClientException {
      throw PmbApiException('Koneksi ke API gagal di $_baseUrl.');
    } on TimeoutException {
      throw const PmbApiException(
        'Permintaan unggah dokumen melewati batas waktu.',
      );
    }
  }

  @override
  Future<DownloadedPmbFile> downloadDocument(int documentId) async {
    final request =
        http.Request(
            'GET',
            Uri.parse('$_baseUrl/registration-documents/$documentId/download'),
          )
          ..headers['Accept'] = 'application/octet-stream'
          ..headers['Authorization'] = 'Bearer ${_requiredToken()}';
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401) await _clearToken();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _decodeResponse(response);
      }
      final disposition = response.headers['content-disposition'] ?? '';
      final filename = RegExp(
        r'filename="?([^";]+)"?',
      ).firstMatch(disposition)?.group(1);
      return DownloadedPmbFile(
        name: filename ?? 'dokumen-pendaftaran',
        bytes: response.bodyBytes,
      );
    } on http.ClientException {
      throw PmbApiException('Koneksi ke API gagal di $_baseUrl.');
    } on TimeoutException {
      throw const PmbApiException('Unduhan dokumen melewati batas waktu.');
    }
  }

  @override
  Future<Map<String, dynamic>> submitRegistration(int registrationId) async =>
      _asMap(
        (await _request(
          'POST',
          '/registrations/$registrationId/submit',
        ))['data'],
      );

  @override
  Future<List<Map<String, dynamic>>> adminRegistrations() async =>
      _rows(await _request('GET', '/admin/registrations'), paginated: true);

  @override
  Future<List<Map<String, dynamic>>> adminUsers() async =>
      _rows(await _request('GET', '/admin/users'));

  @override
  Future<Map<String, dynamic>> createAdminUser({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async => _asMap(
    (await _request(
      'POST',
      '/admin/users',
      body: {'name': name, 'email': email, 'password': password, 'role': role},
    ))['data'],
  );

  @override
  Future<Map<String, dynamic>> updateAdminUserRole(
    int userId,
    String role,
  ) async => _asMap(
    (await _request(
      'PATCH',
      '/admin/users/$userId/role',
      body: {'role': role},
    ))['data'],
  );

  @override
  Future<Map<String, dynamic>> updateRegistrationStatus(
    int registrationId,
    String status,
  ) async => _asMap(
    (await _request(
      'PATCH',
      '/admin/registrations/$registrationId',
      body: {'status': status},
    ))['data'],
  );

  @override
  Future<Map<String, dynamic>> saveTrack(
    Map<String, dynamic> values, {
    int? trackId,
  }) async => _asMap(
    (await _request(
      trackId == null ? 'POST' : 'PATCH',
      trackId == null
          ? '/admin/admission-tracks'
          : '/admin/admission-tracks/$trackId',
      body: values,
    ))['data'],
  );

  @override
  Future<void> deleteTrack(int trackId) async {
    await _request('DELETE', '/admin/admission-tracks/$trackId');
  }

  @override
  Future<Map<String, dynamic>> saveProgram(
    Map<String, dynamic> values, {
    int? programId,
  }) async => _asMap(
    (await _request(
      programId == null ? 'POST' : 'PATCH',
      programId == null
          ? '/admin/study-programs'
          : '/admin/study-programs/$programId',
      body: values,
    ))['data'],
  );

  @override
  Future<void> deleteProgram(int programId) async {
    await _request('DELETE', '/admin/study-programs/$programId');
  }

  @override
  Future<Map<String, dynamic>> savePeriod(
    Map<String, dynamic> values, {
    int? periodId,
  }) async => _asMap(
    (await _request(
      periodId == null ? 'POST' : 'PATCH',
      periodId == null
          ? '/admin/registration-periods'
          : '/admin/registration-periods/$periodId',
      body: values,
    ))['data'],
  );

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(method, Uri.parse('$_baseUrl$path'), body: body);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const PmbApiException(
        'URL API belum dikonfigurasi. Atur PMB_API_URL ke alamat backend yang dapat diakses perangkat ini.',
      );
    }

    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (_token != null) headers['Authorization'] = 'Bearer $_token';
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401) await _clearToken();
      return _decodeResponse(response);
    } on http.ClientException {
      throw PmbApiException('Koneksi ke API gagal di $_baseUrl.');
    } on TimeoutException {
      throw const PmbApiException('Permintaan ke API melewati batas waktu.');
    } on FormatException {
      throw const PmbApiException(
        'API mengirim respons JSON yang tidak valid.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const PmbApiException('Respons API tidak sesuai format JSON.');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (response.statusCode == 401) {
      _token = null;
      throw const PmbApiException('Sesi berakhir. Silakan masuk kembali.');
    }
    final errors = decoded['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) {
          throw PmbApiException(value.first.toString());
        }
      }
    }
    throw PmbApiException(
      decoded['message'] is String
          ? decoded['message'] as String
          : 'Permintaan API gagal (${response.statusCode}).',
    );
  }

  String _requiredToken() {
    final token = _token;
    if (token == null) {
      throw const PmbApiException('Silakan masuk untuk mengunggah dokumen.');
    }
    return token;
  }

  Future<void> _clearToken() async {
    _token = null;
    await _secureStorage.delete(key: 'pmb_access_token');
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const PmbApiException(
      'Data API tidak sesuai format yang diharapkan.',
    );
  }

  static List<Map<String, dynamic>> _rows(
    Map<String, dynamic> response, {
    bool paginated = false,
  }) {
    final data = response['data'];
    final rows = paginated && data is Map<String, dynamic>
        ? data['data']
        : data;
    if (rows is! List) {
      throw const PmbApiException(
        'Daftar API tidak sesuai format yang diharapkan.',
      );
    }
    return rows.map(_asMap).toList();
  }
}

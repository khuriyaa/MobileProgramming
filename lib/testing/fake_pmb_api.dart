import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_application_1/services/pmb_api.dart';

class FakePmbApi implements PmbApi {
  final List<Map<String, dynamic>> _tracks = [
    {'id': 1, 'name': 'Reguler', 'description': 'Jalur umum.'},
    {'id': 2, 'name': 'Beasiswa', 'description': 'Jalur bantuan biaya.'},
    {'id': 3, 'name': 'Prestasi', 'description': 'Jalur prestasi.'},
  ];

  final List<Map<String, dynamic>> _programs = [
    {
      'id': 1,
      'name': 'Informatika',
      'faculty': 'Fakultas Teknik',
      'description': 'Program informatika.',
      'accreditation': 'Baik',
      'requirements': [
        {'name': 'Ijazah atau surat keterangan lulus'},
        {'name': 'Kartu identitas'},
        {'name': 'Pas foto'},
      ],
      'admission_tracks': [
        {'id': 1, 'name': 'Reguler'},
        {'id': 2, 'name': 'Beasiswa'},
        {'id': 3, 'name': 'Prestasi'},
      ],
    },
    {
      'id': 2,
      'name': 'Sistem Informasi',
      'faculty': 'Fakultas Teknik',
      'description': 'Sistem informasi.',
      'accreditation': 'Baik',
      'requirements': [],
      'admission_tracks': [
        {'id': 1, 'name': 'Reguler'},
        {'id': 2, 'name': 'Beasiswa'},
      ],
    },
    {
      'id': 3,
      'name': 'Manajemen',
      'faculty': 'Fakultas Ekonomi',
      'description': 'Program manajemen.',
      'accreditation': 'Baik',
      'requirements': [],
      'admission_tracks': [
        {'id': 1, 'name': 'Reguler'},
        {'id': 3, 'name': 'Prestasi'},
      ],
    },
  ];

  final Map<String, dynamic> _period = {
    'id': 1,
    'name': 'Pendaftaran 2026/2027',
    'starts_at': '2026-01-01',
    'ends_at': '2026-12-31',
    'is_open': true,
  };

  final List<Map<String, dynamic>> _registrations = [
    {
      'id': 1,
      'registration_period_id': 1,
      'study_program_id': 1,
      'admission_track_id': 1,
      'status': 'pending_verification',
      'phone': '08123456789',
      'address': 'Jl. Contoh',
      'created_at': '2026-05-12T00:00:00Z',
      'user': {'name': 'Nadia Putri', 'email': 'nadia@example.test'},
      'registration_period': {'id': 1, 'name': 'Pendaftaran 2026/2027'},
      'study_program': {'id': 1, 'name': 'Informatika'},
      'admission_track': {'id': 1, 'name': 'Reguler'},
      'documents': [
        {'id': 1, 'document_type': 'identity_card', 'original_name': 'ktp.pdf'},
        {'id': 2, 'document_type': 'diploma', 'original_name': 'ijazah.pdf'},
        {'id': 3, 'document_type': 'photo', 'original_name': 'foto.jpg'},
      ],
    },
  ];

  final List<Map<String, dynamic>> _applicantRegistrations = [];
  final List<Map<String, dynamic>> _notifications = [];
  final List<Map<String, dynamic>> _users = [
    {'id': 2, 'name': 'Kiya', 'email': 'kiya@gmail.com', 'role': 'admin'},
    {
      'id': 1,
      'name': 'Nadia Putri',
      'email': 'nadia@example.test',
      'role': 'applicant',
    },
  ];
  int _nextRegistrationId = 2;
  int _nextUserId = 3;
  int? _currentUserId;

  @override
  Future<Map<String, dynamic>?> restoreSession() async => null;

  @override
  Future<Map<String, dynamic>> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    final isAdmin =
        email.toLowerCase() == 'kiya@gmail.com' ||
        email.toLowerCase().startsWith('admin');
    _currentUserId = isAdmin ? 2 : 1;
    return {
      'id': _currentUserId,
      'name': name ?? (isAdmin ? 'Kiya' : 'Calon Mahasiswa'),
      'email': email,
      'role': isAdmin ? 'admin' : 'applicant',
    };
  }

  @override
  Future<void> logout() async {}

  @override
  Future<Map<String, dynamic>?> currentPeriod() async =>
      _period['is_open'] == true ? Map.of(_period) : null;

  @override
  Future<List<Map<String, dynamic>>> periods() async => [Map.of(_period)];

  @override
  Future<List<Map<String, dynamic>>> tracks() async =>
      _tracks.map(Map<String, dynamic>.of).toList();

  @override
  Future<List<Map<String, dynamic>>> programs({
    String? search,
    int? trackId,
  }) async => _programs.map(Map<String, dynamic>.of).toList();

  @override
  Future<List<Map<String, dynamic>>> registrations() async =>
      _applicantRegistrations.map(Map<String, dynamic>.of).toList();

  @override
  Future<List<Map<String, dynamic>>> notifications() async =>
      _notifications.map(Map<String, dynamic>.of).toList();

  @override
  Future<Map<String, dynamic>> saveRegistration(
    Map<String, dynamic> values, {
    int? registrationId,
  }) async {
    final record = {
      'id': registrationId ?? _nextRegistrationId++,
      ...values,
      'status': 'draft',
      'created_at': '2026-12-10T00:00:00Z',
      'user': {'name': 'Calon Mahasiswa', 'email': 'calon@example.test'},
      'registration_period': {'id': 1, 'name': _period['name']},
      'study_program': {
        'id': values['study_program_id'],
        'name': 'Informatika',
      },
      'admission_track': {
        'id': values['admission_track_id'],
        'name': 'Reguler',
      },
      'documents': <Map<String, dynamic>>[],
    };
    if (registrationId == null) {
      _applicantRegistrations.insert(0, record);
    }
    return Map.of(record);
  }

  @override
  Future<void> uploadDocument(
    int registrationId,
    String documentType,
    PlatformFile file,
  ) async {}

  @override
  Future<DownloadedPmbFile> downloadDocument(int documentId) async =>
      DownloadedPmbFile(name: 'dokumen.pdf', bytes: Uint8List(0));

  @override
  Future<Map<String, dynamic>> submitRegistration(int registrationId) async {
    final registration = _applicantRegistrations.firstWhere(
      (item) => item['id'] == registrationId,
    );
    registration['status'] = 'pending_verification';
    return Map.of(registration);
  }

  @override
  Future<List<Map<String, dynamic>>> adminRegistrations() async =>
      _registrations.map(Map<String, dynamic>.of).toList();

  @override
  Future<List<Map<String, dynamic>>> adminUsers() async =>
      _users.map(Map<String, dynamic>.of).toList();

  @override
  Future<Map<String, dynamic>> createAdminUser({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final user = {
      'id': _nextUserId++,
      'name': name,
      'email': email,
      'role': role,
    };
    _users.add(user);
    return Map.of(user);
  }

  @override
  Future<Map<String, dynamic>> updateAdminUserRole(
    int userId,
    String role,
  ) async {
    if (userId == _currentUserId && role != 'admin') {
      throw const PmbApiException(
        'Anda tidak dapat mengubah role akun sendiri.',
      );
    }
    final user = _users.firstWhere((user) => user['id'] == userId);
    user['role'] = role;
    return Map.of(user);
  }

  @override
  Future<Map<String, dynamic>> updateRegistrationStatus(
    int registrationId,
    String status,
  ) async {
    final registration = _registrations.firstWhere(
      (item) => item['id'] == registrationId,
    );
    registration['status'] = status;
    return Map.of(registration);
  }

  @override
  Future<Map<String, dynamic>> saveTrack(
    Map<String, dynamic> values, {
    int? trackId,
  }) async => {'id': trackId ?? 4, ...values};

  @override
  Future<void> deleteTrack(int trackId) async {}

  @override
  Future<Map<String, dynamic>> saveProgram(
    Map<String, dynamic> values, {
    int? programId,
  }) async => {'id': programId ?? 4, ...values};

  @override
  Future<void> deleteProgram(int programId) async {}

  @override
  Future<Map<String, dynamic>> savePeriod(
    Map<String, dynamic> values, {
    int? periodId,
  }) async {
    _period
      ..clear()
      ..addAll({'id': periodId ?? 1, ...values});
    return Map.of(_period);
  }
}

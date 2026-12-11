import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_application_1/services/pmb_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum _UserRole { applicant, admin }

class _StudyProgram {
  const _StudyProgram({
    required this.id,
    required this.name,
    required this.faculty,
    required this.description,
    required this.requirements,
    required this.tracks,
    this.accreditation = 'Baik',
  });

  final int id;
  final String name;
  final String faculty;
  final String description;
  final List<String> requirements;
  final List<String> tracks;
  final String accreditation;
}

class _Registration {
  _Registration({
    required this.id,
    required this.periodId,
    required this.programId,
    required this.trackId,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.program,
    required this.track,
    required this.status,
    required this.documents,
    required this.createdAt,
  });

  final int id;
  final int periodId;
  final int programId;
  final int trackId;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String program;
  final String track;
  String status;
  final Map<String, _RegistrationDocument> documents;
  final DateTime createdAt;
  String? selectionResult;
}

class _RegistrationDocument {
  const _RegistrationDocument({required this.id, required this.name});

  final int id;
  final String name;
}

class PmbConnectApp extends StatefulWidget {
  const PmbConnectApp({required this.api, super.key});

  final PmbApi api;

  @override
  State<PmbConnectApp> createState() => _PmbConnectAppState();
}

class _PmbConnectAppState extends State<PmbConnectApp> {
  final _authFormKey = GlobalKey<FormState>();
  final _registrationFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _searchController = TextEditingController();
  final _programNameController = TextEditingController();
  final _facultyController = TextEditingController();
  final _trackController = TextEditingController();
  final _periodController = TextEditingController(
    text: 'Pendaftaran 2026/2027',
  );
  final _periodStartController = TextEditingController();
  final _periodEndController = TextEditingController();
  final _newUserNameController = TextEditingController();
  final _newUserEmailController = TextEditingController();
  final _newUserPasswordController = TextEditingController();

  final List<_StudyProgram> _programs = [];
  final List<String> _tracks = [];
  final List<Map<String, dynamic>> _users = [];
  final Map<String, int> _trackIds = {};
  final Map<String, String> _trackDescriptions = {};
  final List<Map<String, dynamic>> _notifications = [];
  final Map<String, String> _documents = {};
  final Map<String, PlatformFile> _selectedFiles = {};
  final List<_Registration> _applications = [];

  _Registration? _registration;
  _StudyProgram? _selectedProgram;
  _UserRole _role = _UserRole.applicant;
  int _tabIndex = 0;
  final List<int> _tabHistory = [];
  bool _isRegistering = false;
  bool _isShowingProgramDetail = false;
  bool _isSignedIn = false;
  bool _isLoading = true;
  bool _periodOpen = false;
  bool _hidePassword = true;
  String _selectedTrack = 'Reguler';
  String _selectedFilter = 'Semua jalur';
  String _periodName = 'Tidak ada periode aktif';
  int? _currentPeriodId;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _searchController.dispose();
    _programNameController.dispose();
    _facultyController.dispose();
    _trackController.dispose();
    _periodController.dispose();
    _periodStartController.dispose();
    _periodEndController.dispose();
    _newUserNameController.dispose();
    _newUserEmailController.dispose();
    _newUserPasswordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await widget.api.restoreSession();
      if (user != null) await _applyUserSession(user);
    } on PmbApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _authenticate() async {
    if (!(_authFormKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      final user = await widget.api.authenticate(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _isRegistering ? _nameController.text.trim() : null,
      );
      await _applyUserSession(user);
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _applyUserSession(Map<String, dynamic> user) async {
    final name = user['name'];
    final email = user['email'];
    final role = user['role'];
    if (email is! String || role is! String) {
      throw const PmbApiException('Profil pengguna dari API tidak lengkap.');
    }
    _nameController.text = name is String ? name : '';
    _emailController.text = email;
    setState(() {
      _role = role == 'admin' ? _UserRole.admin : _UserRole.applicant;
      _isSignedIn = true;
      _tabIndex = 0;
      _tabHistory.clear();
    });
    await _loadRemoteData();
  }

  void _recordTabChange(int index) {
    if (_tabIndex == index) return;
    _tabHistory.add(_tabIndex);
    _tabIndex = index;
  }

  void _navigateToTab(int index) {
    if (_tabIndex == index) return;
    setState(() => _recordTabChange(index));
  }

  Future<void> _handleBack() async {
    if (!_isSignedIn && _isRegistering) {
      setState(() => _isRegistering = false);
      return;
    }

    if (_isSignedIn && _isShowingProgramDetail) {
      setState(() {
        _isShowingProgramDetail = false;
        _selectedProgram = null;
      });
      return;
    }

    if (_isSignedIn && _tabHistory.isNotEmpty) {
      setState(() => _tabIndex = _tabHistory.removeLast());
      return;
    }

    await _confirmExit();
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldExit == true) await SystemNavigator.pop();
  }

  Future<void> _loadRemoteData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        widget.api.tracks(),
        widget.api.programs(),
        widget.api.periods(),
        widget.api.currentPeriod(),
        widget.api.notifications(),
        _role == _UserRole.admin
            ? widget.api.adminRegistrations()
            : widget.api.registrations(),
        _role == _UserRole.admin
            ? widget.api.adminUsers()
            : Future.value(<Map<String, dynamic>>[]),
      ]);
      final trackRows = results[0] as List<Map<String, dynamic>>;
      final programRows = results[1] as List<Map<String, dynamic>>;
      final periodRows = results[2] as List<Map<String, dynamic>>;
      final activePeriod = results[3] as Map<String, dynamic>?;
      final notificationRows = results[4] as List<Map<String, dynamic>>;
      final registrationRows = results[5] as List<Map<String, dynamic>>;
      final userRows = results[6] as List<Map<String, dynamic>>;
      final period =
          activePeriod ??
          (_role == _UserRole.admin && periodRows.isNotEmpty
              ? periodRows.first
              : null);
      setState(() {
        _trackIds
          ..clear()
          ..addEntries(
            trackRows.map(
              (row) => MapEntry(row['name'] as String, row['id'] as int),
            ),
          );
        _trackDescriptions
          ..clear()
          ..addEntries(
            trackRows.map(
              (row) => MapEntry(
                row['name'] as String,
                row['description'] as String? ?? 'Jalur penerimaan umum.',
              ),
            ),
          );
        _tracks
          ..clear()
          ..addAll(_trackIds.keys);
        if (_tracks.isNotEmpty && !_tracks.contains(_selectedTrack)) {
          _selectedTrack = _tracks.first;
        }
        _programs
          ..clear()
          ..addAll(programRows.map(_programFromApi));
        _notifications
          ..clear()
          ..addAll(notificationRows);
        _applications
          ..clear()
          ..addAll(registrationRows.map(_registrationFromApi));
        _users
          ..clear()
          ..addAll(userRows);
        _registration = _role == _UserRole.applicant && _applications.isNotEmpty
            ? _applications.first
            : null;
        _currentPeriodId = period?['id'] as int?;
        _periodName = period?['name'] as String? ?? 'Tidak ada periode aktif';
        _periodOpen = activePeriod != null;
        _periodController.text = _periodName;
        _periodStartController.text =
            period?['starts_at'] as String? ?? '${DateTime.now().year}-01-01';
        _periodEndController.text =
            period?['ends_at'] as String? ?? '${DateTime.now().year}-12-31';
      });
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  _StudyProgram _programFromApi(Map<String, dynamic> row) {
    final requirements = row['requirements'];
    final tracks = row['admission_tracks'];
    return _StudyProgram(
      id: row['id'] as int,
      name: row['name'] as String,
      faculty: row['faculty'] as String,
      description: row['description'] as String? ?? '',
      requirements: requirements is List
          ? requirements
                .map((item) => (item as Map<String, dynamic>)['name'] as String)
                .toList()
          : const [],
      tracks: tracks is List
          ? tracks
                .map((item) => (item as Map<String, dynamic>)['name'] as String)
                .toList()
          : const [],
      accreditation: row['accreditation'] as String? ?? 'Belum tersedia',
    );
  }

  _Registration _registrationFromApi(Map<String, dynamic> row) {
    final user = row['user'] as Map<String, dynamic>?;
    final program = row['study_program'] as Map<String, dynamic>? ?? {};
    final track = row['admission_track'] as Map<String, dynamic>? ?? {};
    final period = row['registration_period'] as Map<String, dynamic>? ?? {};
    final documents = row['documents'];
    final result = row['selection_result'] as Map<String, dynamic>?;
    return _Registration(
      id: row['id'] as int,
      periodId:
          (period['id'] as int?) ??
          (row['registration_period_id'] as int? ?? 0),
      programId:
          (program['id'] as int?) ?? (row['study_program_id'] as int? ?? 0),
      trackId:
          (track['id'] as int?) ?? (row['admission_track_id'] as int? ?? 0),
      name: user?['name'] as String? ?? _nameController.text,
      email: user?['email'] as String? ?? _emailController.text,
      phone: row['phone'] as String? ?? '',
      address: row['address'] as String? ?? '',
      program: program['name'] as String? ?? 'Program studi',
      track: track['name'] as String? ?? 'Jalur',
      status: _statusLabel(row['status'] as String? ?? 'draft'),
      documents: documents is List
          ? {
              for (final item in documents)
                _documentLabel(
                  (item as Map<String, dynamic>)['document_type'] as String,
                ): _RegistrationDocument(
                  id: item['id'] as int,
                  name: item['original_name'] as String,
                ),
            }
          : const {},
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
    )..selectionResult = result?['result'] as String?;
  }

  String _statusLabel(String status) => switch (status) {
    'pending_verification' => 'Menunggu verifikasi',
    'needs_revision' => 'Perlu perbaikan',
    'verified' => 'Terverifikasi',
    'accepted' => 'Diterima',
    'rejected' => 'Ditolak',
    _ => 'Draft',
  };

  String _documentLabel(String type) => switch (type) {
    'identity_card' => 'Kartu identitas',
    'diploma' => 'Ijazah / surat keterangan lulus',
    'photo' => 'Pas foto',
    _ => type,
  };

  String _documentType(String label) => switch (label) {
    'Kartu identitas' => 'identity_card',
    'Ijazah / surat keterangan lulus' => 'diploma',
    'Pas foto' => 'photo',
    _ => throw PmbApiException('Jenis dokumen tidak dikenal: $label'),
  };

  Future<void> _signOut() async {
    PmbApiException? logoutError;
    try {
      await widget.api.logout();
    } on PmbApiException catch (error) {
      logoutError = error;
    }
    if (!mounted) return;
    setState(() {
      _isSignedIn = false;
      _role = _UserRole.applicant;
      _isRegistering = false;
      _selectedProgram = null;
      _registration = null;
      _documents.clear();
      _selectedFiles.clear();
      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();
    });
    if (logoutError != null) {
      _showMessage('Keluar lokal berhasil. ${logoutError.message}');
    }
  }

  Future<void> _submitRegistration({bool draft = false}) async {
    if (!(_registrationFormKey.currentState?.validate() ?? false)) return;
    if (_selectedProgram == null || _currentPeriodId == null) {
      _showMessage('Tidak ada periode aktif atau program studi yang dipilih.');
      return;
    }

    final trackId = _trackIds[_selectedTrack];
    if (trackId == null) {
      _showMessage('Jalur penerimaan tidak tersedia dari server.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final saved = await widget.api.saveRegistration({
        'registration_period_id': _currentPeriodId,
        'study_program_id': _selectedProgram!.id,
        'admission_track_id': trackId,
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        if (_registration == null) 'status': 'draft',
      }, registrationId: _registration?.id);
      var registration = _registrationFromApi(saved);
      setState(() => _registration = registration);
      for (final entry in _selectedFiles.entries) {
        await widget.api.uploadDocument(
          registration.id,
          _documentType(entry.key),
          entry.value,
        );
        _documents[entry.key] = entry.value.name;
      }
      if (!draft) {
        final uploaded = await widget.api.registrations();
        final remote = uploaded.firstWhere(
          (item) => item['id'] == registration.id,
          orElse: () => saved,
        );
        final currentDocuments = remote['documents'] as List? ?? const [];
        final documentTypes = currentDocuments
            .map((item) => (item as Map<String, dynamic>)['document_type'])
            .toSet();
        documentTypes.addAll(_selectedFiles.keys.map(_documentType));
        if (documentTypes.length < 3) {
          throw const PmbApiException(
            'Lengkapi dan unggah semua dokumen wajib sebelum mengirim.',
          );
        }
        registration = _registrationFromApi(
          await widget.api.submitRegistration(registration.id),
        );
      }
      setState(() {
        _registration = registration;
        if (registration.status != 'Draft') {
          _applications.removeWhere((item) => item.id == registration.id);
          _applications.insert(0, registration);
        }
        _selectedFiles.clear();
        _tabHistory.clear();
        _tabIndex = 0;
      });
      await _loadRemoteData();
      _showMessage(
        draft ? 'Draft berhasil disimpan.' : 'Pendaftaran berhasil dikirim.',
      );
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeApplicationStatus(
    _Registration registration,
    String status,
  ) async {
    final value = switch (status) {
      'Diterima' => 'accepted',
      'Ditolak' => 'rejected',
      'Perlu perbaikan' => 'needs_revision',
      'Terverifikasi' => 'verified',
      _ => 'pending_verification',
    };
    try {
      await widget.api.updateRegistrationStatus(registration.id, value);
      await _loadRemoteData();
      _showMessage('Status pendaftaran diperbarui.');
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSignedIn) return _buildAuthentication();

    final isAdmin = _role == _UserRole.admin;
    final titles = isAdmin
        ? ['Ringkasan admin', 'Pendaftar', 'Kelola data', 'Notifikasi', 'Akun']
        : ['Beranda', 'Program studi', 'Pendaftaran', 'Notifikasi', 'Riwayat'];
    final pages = isAdmin
        ? [
            _buildAdminDashboard(),
            _buildApplicantQueue(),
            _buildManageData(),
            _buildNotifications(),
            _buildAccount(),
          ]
        : [
            _buildDashboard(),
            _buildCatalog(),
            _buildApplication(),
            _buildNotifications(),
            _buildHistory(),
          ];
    final selectedProgram = _selectedProgram;
    final isShowingProgramDetail =
        _isShowingProgramDetail && selectedProgram != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: isShowingProgramDetail ? 'Kembali ke katalog' : 'Kembali',
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: isShowingProgramDetail
            ? const Text('Detail program studi')
            : Text(titles[_tabIndex]),
        actions: [
          IconButton(
            tooltip: 'Keluar akun',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
          IconButton(
            tooltip: 'Keluar dari aplikasi',
            onPressed: _confirmExit,
            icon: const Icon(Icons.exit_to_app),
          ),
          if (!isShowingProgramDetail)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  isAdmin ? Icons.admin_panel_settings : Icons.school_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
      body: _AmbientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              if (_isLoading) const LinearProgressIndicator(),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 360),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        final curved = CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        );
                        return FadeTransition(
                          opacity: curved,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.035, 0),
                              end: Offset.zero,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey(
                          isShowingProgramDetail
                              ? 'program-${selectedProgram.id}'
                              : 'app-tabs',
                        ),
                        child: isShowingProgramDetail
                            ? _buildProgramDetail(selectedProgram)
                            : IndexedStack(
                                index: _tabIndex,
                                children: List.generate(
                                  pages.length,
                                  (index) => _PageMotion(
                                    active: index == _tabIndex,
                                    child: pages[index],
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: !isShowingProgramDetail
          ? NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: _navigateToTab,
              destinations: isAdmin
                  ? const [
                      NavigationDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        label: 'Ringkasan',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.fact_check_outlined),
                        label: 'Pendaftar',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune),
                        label: 'Kelola',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.notifications_outlined),
                        label: 'Notifikasi',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline),
                        label: 'Akun',
                      ),
                    ]
                  : const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        label: 'Beranda',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.search),
                        label: 'Program',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.edit_document),
                        label: 'Daftar',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.notifications_outlined),
                        label: 'Info',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.history),
                        label: 'Riwayat',
                      ),
                    ],
            )
          : null,
    );
  }

  Widget _buildAuthentication() {
    final colors = Theme.of(context).colorScheme;
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: _AmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: _isRegistering
                            ? 'Kembali ke login'
                            : 'Kembali',
                        onPressed: _handleBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.82, end: 1),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Image.asset(
                        'assets/images/sevima_logo.png',
                        width: 68,
                        height: 68,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'PMB Connect',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRegistering
                          ? 'Buat akun calon mahasiswa untuk memulai pendaftaran.'
                          : 'Temukan program studi dan mulai perjalanan kuliahmu.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 26),
                    Form(
                      key: _authFormKey,
                      child: Column(
                        children: [
                          if (_isRegistering) ...[
                            TextFormField(
                              controller: _nameController,
                              readOnly: !_isRegistering,
                              decoration: const InputDecoration(
                                labelText: 'Nama lengkap',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Nama lengkap wajib diisi'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  !RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  ).hasMatch(value.trim())) {
                                return 'Masukkan alamat email yang valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _hidePassword,
                            decoration: InputDecoration(
                              labelText: 'Kata sandi',
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                tooltip: _hidePassword
                                    ? 'Tampilkan kata sandi'
                                    : 'Sembunyikan kata sandi',
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.length < 8
                                ? 'Kata sandi minimal 8 karakter'
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _authenticate,
                      child: Text(_isRegistering ? 'Buat akun' : 'Masuk'),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _isRegistering = !_isRegistering),
                      child: Text(
                        _isRegistering
                            ? 'Sudah punya akun? Masuk'
                            : 'Belum punya akun? Daftar',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _demoNotice(
                      'Data akun dan pendaftaran diproses oleh API PMB Connect.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final registration = _registration;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF315BC7), Color(0xFF7455C7), Color(0xFFE45B9A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7455C7).withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Penerimaan Mahasiswa Baru',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                _periodName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Icon(
                    _periodOpen
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                    color: Colors.white,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _periodOpen
                        ? 'Pendaftaran sedang dibuka'
                        : 'Pendaftaran sedang ditutup',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Halo, ${_nameController.text.trim().isEmpty ? 'Calon Mahasiswa' : _nameController.text.trim()}!',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          'Pilih jalur yang sesuai dan pantau proses pendaftaranmu di sini.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        if (registration != null) ...[
          _registrationCard(registration),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _statCard(
                '${_programs.length}',
                'Program studi',
                Icons.school_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                '${_tracks.length}',
                'Jalur masuk',
                Icons.route_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _sectionTitle(
          'Jalur penerimaan',
          action: 'Lihat semua',
          onTap: () => _navigateToTab(1),
        ),
        const SizedBox(height: 12),
        ..._tracks.map((track) => _trackCard(track)),
        const SizedBox(height: 18),
        _sectionTitle(
          'Program studi pilihan',
          action: 'Jelajahi',
          onTap: () => _navigateToTab(1),
        ),
        const SizedBox(height: 10),
        ..._programs.take(3).map(_programCard),
      ],
    );
  }

  Widget _buildCatalog() {
    final query = _searchController.text.trim().toLowerCase();
    final programs = _programs.where((program) {
      final matchesSearch =
          program.name.toLowerCase().contains(query) ||
          program.faculty.toLowerCase().contains(query);
      final matchesTrack =
          _selectedFilter == 'Semua jalur' ||
          program.tracks.contains(_selectedFilter);
      return matchesSearch && matchesTrack;
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari program studi',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close),
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _selectedFilter,
          decoration: const InputDecoration(
            labelText: 'Filter jalur penerimaan',
            border: OutlineInputBorder(),
          ),
          items: ['Semua jalur', ..._tracks]
              .map(
                (track) => DropdownMenuItem(value: track, child: Text(track)),
              )
              .toList(),
          onChanged: (value) =>
              setState(() => _selectedFilter = value ?? 'Semua jalur'),
        ),
        const SizedBox(height: 14),
        Text(
          '${programs.length} program studi tersedia',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (programs.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Text('Tidak ada program studi yang cocok dengan pencarian.'),
          ),
        ...programs.map(_programCard),
      ],
    );
  }

  Widget _programCard(_StudyProgram program) {
    return _InteractiveSurface(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.school_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          title: Text(
            program.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              '${program.faculty}\nAkreditasi ${program.accreditation}',
            ),
          ),
          isThreeLine: true,
          trailing: IconButton(
            tooltip: 'Lihat detail ${program.name}',
            icon: const Icon(Icons.info_outline),
            onPressed: () => setState(() {
              _selectedProgram = program;
              _isShowingProgramDetail = true;
            }),
          ),
          onTap: () => setState(() {
            _selectedProgram = program;
            _isShowingProgramDetail = false;
            _recordTabChange(2);
            if (program.tracks.isNotEmpty) {
              _selectedTrack = program.tracks.first;
            }
          }),
        ),
      ),
    );
  }

  Widget _buildProgramDetail(_StudyProgram program) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.school,
            size: 32,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          program.name,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(program.faculty),
        const SizedBox(height: 20),
        _infoCard(
          'Tentang program studi',
          program.description,
          Icons.info_outline,
        ),
        const SizedBox(height: 14),
        _infoCard('Akreditasi', program.accreditation, Icons.verified_outlined),
        const SizedBox(height: 22),
        Text(
          'Persyaratan pendaftaran',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...program.requirements.map(
          (requirement) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline),
            title: Text(requirement),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _periodOpen
              ? () {
                  setState(() {
                    _isShowingProgramDetail = false;
                    _recordTabChange(2);
                    _selectedFilter = 'Semua jalur';
                    if (program.tracks.isNotEmpty) {
                      _selectedTrack = program.tracks.first;
                    }
                  });
                }
              : null,
          icon: const Icon(Icons.edit_document),
          label: const Text('Daftar program ini'),
        ),
      ],
    );
  }

  Widget _buildApplication() {
    if (_registration != null &&
        !['Draft', 'Perlu perbaikan'].contains(_registration!.status)) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _registrationCard(_registration!),
          const SizedBox(height: 16),
          _demoNotice('Berkas tersimpan privat di server.'),
          const SizedBox(height: 14),
          if (['Draft', 'Perlu perbaikan'].contains(_registration!.status)) ...[
            OutlinedButton.icon(
              onPressed: _editDraft,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Lanjutkan mengisi draft'),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: () => _navigateToTab(4),
            icon: const Icon(Icons.history),
            label: const Text('Lihat riwayat pendaftaran'),
          ),
        ],
      );
    }
    return Form(
      key: _registrationFormKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Formulir pendaftaran',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text('Isi data diri dan lampirkan dokumen persyaratan.'),
          const SizedBox(height: 18),
          if (!_periodOpen) ...[
            _demoNotice(
              'Periode pendaftaran sedang ditutup. Formulir tidak dapat dikirim.',
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama lengkap',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nama lengkap wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email aktif',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null ||
                  !RegExp(
                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                  ).hasMatch(value.trim())) {
                return 'Masukkan alamat email yang valid';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<_StudyProgram>(
            value: _selectedProgram,
            decoration: const InputDecoration(
              labelText: 'Program studi',
              border: OutlineInputBorder(),
            ),
            items: _programs
                .map(
                  (program) => DropdownMenuItem(
                    value: program,
                    child: Text(program.name),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _selectedProgram = value),
            validator: (value) => value == null ? 'Pilih program studi' : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _tracks.contains(_selectedTrack) ? _selectedTrack : null,
            decoration: const InputDecoration(
              labelText: 'Jalur penerimaan',
              border: OutlineInputBorder(),
            ),
            items: _tracks
                .map(
                  (track) => DropdownMenuItem(value: track, child: Text(track)),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _selectedTrack = value ?? '';
            }),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor telepon',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _addressController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Alamat lengkap',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Dokumen persyaratan',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final document in const [
            'Kartu identitas',
            'Ijazah / surat keterangan lulus',
            'Pas foto',
          ])
            Card(
              child: ListTile(
                leading: Icon(
                  _documents.containsKey(document)
                      ? Icons.check_circle
                      : Icons.attach_file,
                  color: _documents.containsKey(document) ? Colors.green : null,
                ),
                title: Text(document),
                subtitle: Text(_documents[document] ?? 'Belum dilampirkan'),
                trailing: TextButton(
                  onPressed: () => _addDocument(document),
                  child: Text(
                    _documents.containsKey(document) ? 'Ubah' : 'Lampirkan',
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          _demoNotice('Berkas diunggah ke penyimpanan privat server.'),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _periodOpen ? () => _submitRegistration() : null,
            icon: const Icon(Icons.send),
            label: const Text('Kirim pendaftaran'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _submitRegistration(draft: true),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Simpan sebagai draft'),
          ),
        ],
      ),
    );
  }

  void _editDraft() {
    final registration = _registration;
    if (registration == null ||
        !['Draft', 'Perlu perbaikan'].contains(registration.status)) {
      return;
    }
    setState(() {
      _nameController.text = registration.name;
      _emailController.text = registration.email;
      _selectedProgram = _programs.firstWhere(
        (program) => program.id == registration.programId,
      );
      _selectedTrack = registration.track;
      _phoneController.text = registration.phone;
      _addressController.text = registration.address;
      _documents
        ..clear()
        ..addEntries(
          registration.documents.entries.map(
            (entry) => MapEntry(entry.key, entry.value.name),
          ),
        );
      _recordTabChange(2);
    });
  }

  Future<void> _addDocument(String document) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.size > 5 * 1024 * 1024) {
        _showMessage('Ukuran dokumen maksimal 5 MB.');
        return;
      }
      setState(() {
        _documents[document] = file.name;
        _selectedFiles[document] = file;
      });
    } on PlatformException catch (error) {
      _showMessage('Pemilih berkas gagal: ${error.message ?? error.code}');
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _downloadDocument(_RegistrationDocument document) async {
    try {
      final file = await widget.api.downloadDocument(document.id);
      final savedPath = await FilePicker.saveFile(
        fileName: file.name,
        bytes: file.bytes,
      );
      if (savedPath != null || kIsWeb) {
        _showMessage('Dokumen berhasil diunduh.');
      }
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    } on PlatformException catch (error) {
      _showMessage(
        'Dokumen tidak dapat disimpan: ${error.message ?? error.code}',
      );
    }
  }

  Widget _buildNotifications() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_notifications.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Text('Belum ada notifikasi.'),
          ),
        ..._notifications.map(
          (notification) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.notifications_active_outlined),
              ),
              title: Text(notification['title'] as String? ?? 'PMB Connect'),
              subtitle: Text(notification['message'] as String? ?? ''),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistory() {
    if (_applications.isEmpty) {
      return _emptyState(
        icon: Icons.history,
        title: 'Belum ada riwayat pendaftaran',
        message: 'Pendaftaran yang kamu kirim akan tampil di halaman ini.',
        action: 'Mulai mendaftar',
        onTap: () => _navigateToTab(2),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Riwayat pendaftaran',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        ..._applications.map(
          (registration) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                _registrationCard(registration),
                if (registration.selectionResult != null)
                  _infoCard(
                    'Hasil seleksi',
                    registration.selectionResult == 'accepted'
                        ? 'Diterima'
                        : 'Ditolak',
                    Icons.emoji_events_outlined,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAdminDashboard() {
    final pending = _applications
        .where((application) => application.status == 'Menunggu verifikasi')
        .length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF315BC7), Color(0xFF7455C7), Color(0xFFE45B9A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7455C7).withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(height: 12),
              Text(
                'Penerimaan Mahasiswa Baru',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(_periodName, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _demoNotice('Data ringkasan dimuat dari backend PMB Connect.'),
        const SizedBox(height: 16),
        Text(
          'Ringkasan penerimaan',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _statCard(
                '${_applications.length}',
                'Pendaftar',
                Icons.people_outline,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                '$pending',
                'Menunggu cek',
                Icons.hourglass_empty,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _infoCard(
          'Periode aktif',
          _periodName,
          _periodOpen ? Icons.event_available : Icons.event_busy,
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => _navigateToTab(1),
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('Periksa pendaftar'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _navigateToTab(2),
          icon: const Icon(Icons.settings_outlined),
          label: const Text('Kelola data penerimaan'),
        ),
      ],
    );
  }

  Widget _buildApplicantQueue() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Pemeriksaan berkas',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (_applications.isEmpty)
          _demoNotice('Belum ada pendaftaran untuk diperiksa.')
        else
          ..._applications.map((registration) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _registrationCard(registration),
                const SizedBox(height: 10),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Berkas untuk diperiksa'),
                  leading: const Icon(Icons.description_outlined),
                  children: [
                    ...registration.documents.entries.map(
                      (entry) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.key),
                        subtitle: Text(entry.value.name),
                        trailing: IconButton(
                          tooltip: 'Unduh ${entry.value.name}',
                          onPressed: () => _downloadDocument(entry.value),
                          icon: const Icon(Icons.download_outlined),
                        ),
                      ),
                    ),
                    const _PrototypeNotice(
                      text:
                          'Berkas tersimpan privat di server. Unduh hanya untuk proses verifikasi.',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () =>
                      _changeApplicationStatus(registration, 'Diterima'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Tandai diterima'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () =>
                      _changeApplicationStatus(registration, 'Perlu perbaikan'),
                  icon: const Icon(Icons.replay),
                  label: const Text('Minta perbaikan berkas'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () =>
                      _changeApplicationStatus(registration, 'Ditolak'),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Tolak pendaftaran'),
                ),
                const SizedBox(height: 20),
              ],
            );
          }),
      ],
    );
  }

  Widget _buildManageData() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Kelola penerimaan',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Pengguna',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _addUser,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Tambah pengguna'),
            ),
          ],
        ),
        ..._users.map((user) {
          final role = user['role'] as String? ?? 'applicant';
          final isCurrentUser =
              (user['email'] as String?)?.toLowerCase() ==
              _emailController.text.toLowerCase();
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              role == 'admin'
                  ? Icons.admin_panel_settings_outlined
                  : Icons.school_outlined,
            ),
            title: Text(user['name'] as String? ?? 'Pengguna'),
            subtitle: Text(user['email'] as String? ?? ''),
            trailing: Tooltip(
              message: isCurrentUser
                  ? 'Role akun sendiri tidak dapat diubah'
                  : 'Ubah role pengguna',
              child: DropdownButton<String>(
                key: ValueKey('user-role-${user['id']}'),
                value: role,
                items: const [
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(
                    value: 'applicant',
                    child: Text('Mahasiswa'),
                  ),
                ],
                onChanged: isCurrentUser
                    ? null
                    : (newRole) {
                        if (newRole != null && newRole != role) {
                          _changeUserRole(user, newRole);
                        }
                      },
              ),
            ),
          );
        }),
        const Divider(height: 28),
        TextField(
          controller: _periodController,
          decoration: const InputDecoration(
            labelText: 'Nama periode pendaftaran',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _periodStartController,
          decoration: const InputDecoration(
            labelText: 'Tanggal mulai (YYYY-MM-DD)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _periodEndController,
          decoration: const InputDecoration(
            labelText: 'Tanggal akhir (YYYY-MM-DD)',
            border: OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Periode pendaftaran dibuka'),
          subtitle: Text(
            _periodOpen
                ? 'Calon mahasiswa dapat mengirim formulir'
                : 'Pengiriman formulir dinonaktifkan',
          ),
          value: _periodOpen,
          onChanged: (value) => setState(() {
            _periodOpen = value;
            _periodName = _periodController.text.trim().isEmpty
                ? 'Periode pendaftaran'
                : _periodController.text.trim();
          }),
        ),
        FilledButton(
          onPressed: _savePeriod,
          child: const Text('Simpan periode'),
        ),
        const SizedBox(height: 24),
        Text(
          'Jalur penerimaan',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        ..._tracks.map(
          (track) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.route_outlined),
            title: Text(track),
            trailing: IconButton(
              tooltip: 'Hapus jalur $track',
              onPressed: _tracks.length <= 1 ? null : () => _deleteTrack(track),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _addTrack,
          icon: const Icon(Icons.add),
          label: const Text('Tambah jalur'),
        ),
        const SizedBox(height: 24),
        Text(
          'Program studi',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        ..._programs.map(
          (program) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.school_outlined),
            title: Text(program.name),
            subtitle: Text(program.faculty),
            trailing: PopupMenuButton<String>(
              tooltip: 'Kelola ${program.name}',
              onSelected: (action) {
                if (action == 'edit') {
                  _editProgram(program);
                } else {
                  _deleteProgram(program);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                if (_programs.length > 1)
                  const PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _addProgram,
          icon: const Icon(Icons.add),
          label: const Text('Tambah program studi'),
        ),
      ],
    );
  }

  Future<void> _addUser() async {
    _newUserNameController.clear();
    _newUserEmailController.clear();
    _newUserPasswordController.clear();
    final formKey = GlobalKey<FormState>();
    var selectedRole = 'applicant';
    final userData = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah pengguna'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _newUserNameController,
                  decoration: const InputDecoration(labelText: 'Nama lengkap'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama wajib diisi'
                      : null,
                ),
                TextFormField(
                  controller: _newUserEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) {
                    if (value == null ||
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value.trim())) {
                      return 'Masukkan alamat email yang valid';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _newUserPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kata sandi'),
                  validator: (value) => value == null || value.length < 8
                      ? 'Kata sandi minimal 8 karakter'
                      : null,
                ),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(
                      value: 'applicant',
                      child: Text('Mahasiswa'),
                    ),
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedRole = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogContext, {
                  'name': _newUserNameController.text.trim(),
                  'email': _newUserEmailController.text.trim(),
                  'password': _newUserPasswordController.text,
                  'role': selectedRole,
                });
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
    if (userData == null) return;

    try {
      final user = await widget.api.createAdminUser(
        name: userData['name']!,
        email: userData['email']!,
        password: userData['password']!,
        role: userData['role']!,
      );
      setState(() => _users.add(user));
      _showMessage('Pengguna berhasil ditambahkan.');
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _changeUserRole(Map<String, dynamic> user, String role) async {
    try {
      final updated = await widget.api.updateAdminUserRole(
        user['id'] as int,
        role,
      );
      setState(() {
        final index = _users.indexWhere((item) => item['id'] == user['id']);
        if (index >= 0) _users[index] = updated;
      });
      _showMessage('Role pengguna berhasil diubah.');
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _addTrack() async {
    _trackController.clear();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah jalur penerimaan'),
        content: TextField(
          controller: _trackController,
          decoration: const InputDecoration(labelText: 'Nama jalur'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, _trackController.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (value == null) return;
    if (value.isEmpty) {
      _showMessage('Nama jalur wajib diisi.');
      return;
    }
    if (_tracks.any((track) => track.toLowerCase() == value.toLowerCase())) {
      _showMessage('Jalur penerimaan tersebut sudah tersedia.');
      return;
    }
    try {
      final track = await widget.api.saveTrack({
        'name': value,
        'description': 'Jalur penerimaan $value.',
        'is_active': true,
      });
      setState(() {
        _trackIds[value] = track['id'] as int;
        _trackDescriptions[value] =
            track['description'] as String? ?? 'Jalur penerimaan $value.';
        _tracks.add(value);
      });
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _deleteTrack(String name) async {
    final id = _trackIds[name];
    if (id == null) return;
    try {
      await widget.api.deleteTrack(id);
      setState(() {
        _tracks.remove(name);
        _trackIds.remove(name);
        _trackDescriptions.remove(name);
        if (_selectedTrack == name) {
          _selectedTrack = _tracks.first;
        }
        if (_selectedFilter == name) _selectedFilter = 'Semua jalur';
      });
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _addProgram() async {
    _programNameController.clear();
    _facultyController.clear();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah program studi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _programNameController,
              decoration: const InputDecoration(
                labelText: 'Nama program studi',
              ),
            ),
            TextField(
              controller: _facultyController,
              decoration: const InputDecoration(labelText: 'Fakultas'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              _programNameController.text.trim(),
              _facultyController.text.trim(),
            ]),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (result == null) return;
    if (result.first.isEmpty || result.last.isEmpty) {
      _showMessage('Nama program studi dan fakultas wajib diisi.');
      return;
    }
    if (_programs.any(
      (program) => program.name.toLowerCase() == result.first.toLowerCase(),
    )) {
      _showMessage('Nama program studi tersebut sudah digunakan.');
      return;
    }
    if (_tracks.isEmpty) {
      _showMessage('Tambahkan jalur penerimaan sebelum membuat program.');
      return;
    }
    try {
      final program = await widget.api.saveProgram({
        'name': result.first,
        'faculty': result.last,
        'description': 'Informasi program studi akan dilengkapi oleh admin.',
        'accreditation': 'Belum tersedia',
        'is_active': true,
        'track_ids': _trackIds.values.toList(),
        'requirements': const [
          {'name': 'Ijazah atau surat keterangan lulus', 'is_required': true},
          {'name': 'Kartu identitas', 'is_required': true},
          {'name': 'Pas foto', 'is_required': true},
        ],
      });
      setState(() => _programs.add(_programFromApi(program)));
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _editProgram(_StudyProgram program) async {
    final nameController = TextEditingController(text: program.name);
    final facultyController = TextEditingController(text: program.faculty);
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah program studi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama program studi',
              ),
            ),
            TextField(
              controller: facultyController,
              decoration: const InputDecoration(labelText: 'Fakultas'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              nameController.text.trim(),
              facultyController.text.trim(),
            ]),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameController.dispose();
    facultyController.dispose();
    if (result == null) return;
    if (result.first.isEmpty || result.last.isEmpty) {
      _showMessage('Nama program studi dan fakultas wajib diisi.');
      return;
    }
    if (_programs.any(
      (candidate) =>
          candidate != program &&
          candidate.name.toLowerCase() == result.first.toLowerCase(),
    )) {
      _showMessage('Nama program studi tersebut sudah digunakan.');
      return;
    }

    try {
      final updated = await widget.api.saveProgram({
        'name': result.first,
        'faculty': result.last,
        'description': program.description,
        'accreditation': program.accreditation,
        'is_active': true,
        'track_ids': program.tracks
            .map((name) => _trackIds[name])
            .whereType<int>()
            .toList(),
        'requirements': program.requirements
            .map((name) => {'name': name, 'is_required': true})
            .toList(),
      }, programId: program.id);
      final updatedProgram = _programFromApi(updated);
      setState(() {
        final index = _programs.indexOf(program);
        if (index >= 0) _programs[index] = updatedProgram;
      });
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _deleteProgram(_StudyProgram program) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus program studi?'),
        content: Text(
          'Program ${program.name} akan dihapus dari katalog penerimaan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || shouldDelete != true) return;
    try {
      await widget.api.deleteProgram(program.id);
      setState(() => _programs.remove(program));
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _savePeriod() async {
    final name = _periodController.text.trim();
    if (name.isEmpty) {
      _showMessage('Nama periode wajib diisi.');
      return;
    }
    try {
      final period = await widget.api.savePeriod({
        'name': name,
        'starts_at': _periodStartController.text.trim(),
        'ends_at': _periodEndController.text.trim(),
        'is_open': _periodOpen,
      }, periodId: _currentPeriodId);
      setState(() {
        _currentPeriodId = period['id'] as int;
        _periodName = period['name'] as String;
      });
      await _loadRemoteData();
      _showMessage('Periode pendaftaran tersimpan.');
    } on PmbApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Widget _buildAccount() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CircleAvatar(
          radius: 36,
          child: Icon(Icons.admin_panel_settings, size: 34),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            _emailController.text,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        const Center(child: Text('Administrator')),
        const SizedBox(height: 24),
        _demoNotice('Akses administrasi dilindungi autentikasi backend.'),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }

  Widget _registrationCard(_Registration registration) {
    final color = switch (registration.status) {
      'Diterima' => Colors.green,
      'Ditolak' => Colors.red,
      'Perlu perbaikan' => Colors.deepOrange,
      _ => Colors.blue,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    registration.program,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
                Chip(
                  label: Text(registration.status),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: color.withValues(alpha: 0.12),
                  side: BorderSide.none,
                  labelStyle: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text('${registration.name} · Jalur ${registration.track}'),
            const SizedBox(height: 3),
            Text(
              registration.email,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text('Dikirim ${_formatDate(registration.createdAt)}'),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _trackCard(String track) {
    final icon = switch (track.toLowerCase()) {
      'beasiswa' => Icons.auto_awesome_outlined,
      'prestasi' => Icons.emoji_events_outlined,
      _ => Icons.account_balance_outlined,
    };
    return _InteractiveSurface(
      child: Card(
        margin: const EdgeInsets.only(bottom: 9),
        child: ListTile(
          leading: CircleAvatar(child: Icon(icon)),
          title: Text(
            track,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(_trackDescriptions[track] ?? 'Jalur penerimaan umum.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => setState(() {
            _selectedFilter = track;
            _recordTabChange(1);
          }),
        ),
      ),
    );
  }

  Widget _sectionTitle(
    String title, {
    required String action,
    required VoidCallback onTap,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    );
  }

  Widget _statCard(String value, String label, IconData icon) {
    final count = int.tryParse(value);
    final valueStyle = Theme.of(
      context,
    ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Theme.of(context).colorScheme.tertiary),
            ),
            const SizedBox(height: 12),
            if (count == null)
              Text(value, style: valueStyle)
            else
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: count),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, animatedCount, _) =>
                    Text('$animatedCount', style: valueStyle),
              ),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String title, String body, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: Theme.of(context).colorScheme.secondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _demoNotice(String text) {
    return _PrototypeNotice(text: text);
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
    required String action,
    required VoidCallback onTap,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

class _PrototypeNotice extends StatelessWidget {
  const _PrototypeNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PageMotion extends StatelessWidget {
  const _PageMotion({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !active,
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: AnimatedSlide(
          offset: active ? Offset.zero : const Offset(0.035, 0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          child: AnimatedScale(
            scale: active ? 1 : 0.985,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _InteractiveSurface extends StatefulWidget {
  const _InteractiveSurface({required this.child});

  final Widget child;

  @override
  State<_InteractiveSurface> createState() => _InteractiveSurfaceState();
}

class _InteractiveSurfaceState extends State<_InteractiveSurface> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.985 : (_hovered ? 1.015 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class _AmbientBackdrop extends StatefulWidget {
  const _AmbientBackdrop({required this.child});

  final Widget child;

  @override
  State<_AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<_AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _glow({
    required Alignment alignment,
    required Color color,
    required double size,
    required double phase,
  }) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final progress = _controller.value - 0.5;
            return Transform.translate(
              offset: Offset(progress * 34 * phase, progress * -24 * phase),
              child: child,
            );
          },
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: 0.28),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCE8FF), Color(0xFFE9DDF8), Color(0xFFFFDDEB)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _glow(
            alignment: const Alignment(0.95, -0.8),
            color: const Color(0xFF315BC7),
            size: 360,
            phase: 1,
          ),
          _glow(
            alignment: const Alignment(-0.95, 0.95),
            color: const Color(0xFFE45B9A),
            size: 400,
            phase: -1,
          ),
          _glow(
            alignment: const Alignment(0.75, 0.9),
            color: const Color(0xFF7455C7),
            size: 320,
            phase: 0.65,
          ),
          widget.child,
        ],
      ),
    );
  }
}

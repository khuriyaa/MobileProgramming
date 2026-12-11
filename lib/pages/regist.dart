import 'package:flutter/material.dart';
import 'package:flutter_application_1/css/regist_ui.dart';

class RegistPage extends StatefulWidget {
  const RegistPage({required this.onToggleTheme, super.key});

  final VoidCallback onToggleTheme;

  @override
  State<RegistPage> createState() => _RegistPageState();
}

class _RegistPageState extends State<RegistPage> {
  static const List<Map<String, String>> _courses = [
    {
      'name': 'Pendidikan Agama',
      'code': 'MKU101',
      'credits': '2 SKS',
      'time': 'Senin, 08.00–09.40',
    },
    {
      'name': 'Bahasa Indonesia',
      'code': 'MKU102',
      'credits': '2 SKS',
      'time': 'Selasa, 10.00–11.40',
    },
    {
      'name': 'Algoritma dan Pemrograman',
      'code': 'TI201',
      'credits': '3 SKS',
      'time': 'Rabu, 08.00–10.30',
    },
    {
      'name': 'Matematika Diskrit',
      'code': 'TI202',
      'credits': '3 SKS',
      'time': 'Kamis, 13.00–15.30',
    },
    {
      'name': 'Basis Data',
      'code': 'TI203',
      'credits': '3 SKS',
      'time': 'Jumat, 08.00–10.30',
    },
    {
      'name': 'Jaringan Komputer',
      'code': 'TI204',
      'credits': '3 SKS',
      'time': 'Jumat, 13.00–15.30',
    },
  ];

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _majorController = TextEditingController();
  final _addressController = TextEditingController();
  final Set<String> _selectedCourses = {};
  String? _gender;

  @override
  void dispose() {
    _fullNameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _majorController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _toggleCourse(String code, bool selected) {
    if (selected && _selectedCourses.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal memilih 4 mata kuliah')),
      );
      return;
    }

    setState(() {
      if (selected) {
        _selectedCourses.add(code);
      } else {
        _selectedCourses.remove(code);
      }
    });
  }

  void _submit() {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    if (_selectedCourses.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 3 mata kuliah sebelum mengirim data'),
        ),
      );
      return;
    }
    if (!isFormValid) return;

    Navigator.of(context).pushReplacementNamed<void, void>('/control-flow');
  }

  Future<void> _confirmBackToLogin() async {
    final navigator = Navigator.of(context);
    final shouldReturnToLogin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi kembali'),
        content: const Text(
          'Apakah Anda yakin ingin kembali ke halaman awal atau halaman login? '
          'Data pendaftaran yang belum dikirim akan hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, ke halaman login'),
          ),
        ],
      ),
    );

    if (!mounted || shouldReturnToLogin != true) return;
    navigator.pushNamedAndRemoveUntil<void>('/', (route) => false);
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bagian ini wajib diisi';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = colors.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        title: const Text(
          'Pendaftaran Mahasiswa',
          style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: isDarkMode
                ? 'Aktifkan tema terang'
                : 'Aktifkan tema gelap',
            onPressed: widget.onToggleTheme,
            icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
          ),
          TextButton.icon(
            onPressed: _confirmBackToLogin,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali ke login'),
            style: TextButton.styleFrom(foregroundColor: colors.primary),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: RegistEntrance(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const RegistPageHeading(
                    title: 'Lengkapi Data Mahasiswa',
                    subtitle:
                        'Isi data diri dengan benar, lalu pilih 3 sampai 4 '
                        'mata kuliah yang ingin diambil.',
                  ),
                  const SizedBox(height: 24),
                  const RegistSectionHeading(
                    number: '01',
                    title: 'Data diri',
                    subtitle: 'Informasi dasar mahasiswa',
                  ),
                  const SizedBox(height: 14),
                  RegistFormField(
                    controller: _fullNameController,
                    label: 'Nama lengkap',
                    hint: 'Masukkan nama sesuai identitas',
                    icon: Icons.person_outline_rounded,
                    validator: _requiredValidator,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 560) {
                        return Column(
                          children: [
                            RegistFormField(
                              controller: _studentIdController,
                              label: 'NIM',
                              hint: 'Contoh: 2310101001',
                              icon: Icons.badge_outlined,
                              validator: _requiredValidator,
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 16),
                            _buildGenderField(),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: RegistFormField(
                              controller: _studentIdController,
                              label: 'NIM',
                              hint: 'Contoh: 2310101001',
                              icon: Icons.badge_outlined,
                              validator: _requiredValidator,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(child: _buildGenderField()),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final emailField = RegistFormField(
                        controller: _emailController,
                        label: 'Email',
                        hint: 'nama@email.com',
                        icon: Icons.mail_outline_rounded,
                        validator: (value) {
                          final requiredError = _requiredValidator(value);
                          if (requiredError != null) return requiredError;
                          if (!RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(value!.trim())) {
                            return 'Masukkan alamat email yang valid';
                          }
                          return null;
                        },
                        keyboardType: TextInputType.emailAddress,
                      );
                      final phoneField = RegistFormField(
                        controller: _phoneController,
                        label: 'Nomor telepon',
                        hint: 'Contoh: 081234567890',
                        icon: Icons.phone_outlined,
                        validator: _requiredValidator,
                        keyboardType: TextInputType.phone,
                      );
                      if (constraints.maxWidth < 560) {
                        return Column(
                          children: [
                            emailField,
                            const SizedBox(height: 16),
                            phoneField,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: emailField),
                          const SizedBox(width: 16),
                          Expanded(child: phoneField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  RegistFormField(
                    controller: _majorController,
                    label: 'Program studi',
                    hint: 'Contoh: Informatika',
                    icon: Icons.school_outlined,
                    validator: _requiredValidator,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  RegistFormField(
                    controller: _addressController,
                    label: 'Alamat lengkap',
                    hint: 'Masukkan alamat tempat tinggal',
                    icon: Icons.location_on_outlined,
                    validator: _requiredValidator,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 28),
                  const RegistSectionHeading(
                    number: '02',
                    title: 'Pilih mata kuliah',
                    subtitle: 'Pilih minimal 3 dan maksimal 4 mata kuliah',
                  ),
                  const SizedBox(height: 10),
                  RegistSelectionCounter(selected: _selectedCourses.length),
                  const SizedBox(height: 14),
                  ..._courses.map(
                    (course) => RegistSelectableCourseCard(
                      course: course,
                      selected: _selectedCourses.contains(course['code']),
                      onChanged: (selected) =>
                          _toggleCourse(course['code']!, selected),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const RegistNotice(
                    'Pastikan data diri dan pilihan mata kuliah sudah benar '
                    'sebelum mengirim formulir.',
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text(
                        'Kirim Pendaftaran',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderField() {
    return DropdownButtonFormField<String>(
      value: _gender,
      isExpanded: true,
      decoration: RegistInputDecoration.build(
        context: context,
        label: 'Jenis kelamin',
        hint: 'Pilih jenis kelamin',
        icon: Icons.wc_outlined,
      ),
      items: const [
        DropdownMenuItem(value: 'Laki-laki', child: Text('Laki-laki')),
        DropdownMenuItem(value: 'Perempuan', child: Text('Perempuan')),
      ],
      onChanged: (value) => setState(() => _gender = value),
      validator: (value) => value == null ? 'Pilih jenis kelamin' : null,
    );
  }
}

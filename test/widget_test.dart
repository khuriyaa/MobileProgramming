import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/testing/fake_pmb_api.dart';

Future<void> signInAsApplicant(WidgetTester tester) async {
  await tester.pumpWidget(MyApp(api: FakePmbApi()));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, 'calon@example.com');
  await tester.enterText(find.byType(TextFormField).last, 'password123');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Login hanya meminta email dan kata sandi serta menampilkan logo',
    (tester) async {
      await tester.pumpWidget(MyApp(api: FakePmbApi()));
      await tester.pumpAndSettle();

      expect(find.text('Calon mahasiswa'), findsNothing);
      expect(find.text('Admin'), findsNothing);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Kata sandi'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/sevima_logo.png',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Tombol kembali di login meminta konfirmasi keluar', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(api: FakePmbApi()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari aplikasi?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('PMB Connect'), findsOneWidget);
  });

  testWidgets('Tombol keluar mengonfirmasi exit dan logout kembali ke login', (
    tester,
  ) async {
    var exitRequested = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exitRequested = true;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await signInAsApplicant(tester);
    await tester.tap(find.byTooltip('Keluar dari aplikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari aplikasi?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Keluar akun'), findsOneWidget);

    await tester.tap(find.byTooltip('Keluar dari aplikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(exitRequested, isTrue);

    await tester.tap(find.byTooltip('Keluar akun'));
    await tester.pumpAndSettle();
    expect(find.text('PMB Connect'), findsOneWidget);
    expect(find.byTooltip('Keluar akun'), findsNothing);
  });

  testWidgets('Tombol kembali kembali ke tab sebelumnya', (tester) async {
    await signInAsApplicant(tester);

    await tester.tap(find.text('Program'));
    await tester.pumpAndSettle();
    expect(find.text('Program studi'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('Tombol mata menampilkan dan menyembunyikan kata sandi', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(api: FakePmbApi()));
    await tester.pumpAndSettle();

    final passwordField = find.byType(TextFormField).last;
    final editablePassword = find.descendant(
      of: passwordField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);

    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editablePassword).obscureText, isFalse);

    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);
  });

  testWidgets('Admin dapat menambah pengguna dan mengubah role-nya', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(api: FakePmbApi()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'kiya@gmail.com');
    await tester.enterText(find.byType(TextFormField).last, 'kiya150905');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kelola'));
    await tester.pumpAndSettle();
    expect(find.text('kiya@gmail.com'), findsOneWidget);

    await tester.tap(find.text('Tambah pengguna'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Pengguna Baru');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'baru@example.test',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
    await tester.pumpAndSettle();
    expect(find.text('baru@example.test'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('user-role-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mahasiswa').last);
    await tester.pumpAndSettle();
    expect(find.text('Role pengguna berhasil diubah.'), findsOneWidget);
  });

  testWidgets('Memilih prodi membuka formulir, bukan halaman detail', (
    tester,
  ) async {
    await signInAsApplicant(tester);
    expect(find.text('Pendaftaran 2026/2027'), findsOneWidget);

    await tester.tap(find.text('Program'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Manajemen');
    await tester.pumpAndSettle();
    expect(find.text('Manajemen'), findsNWidgets(2));
    expect(find.text('Informatika'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    final filter = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beasiswa').last);
    await tester.pumpAndSettle();
    expect(find.text('Informatika'), findsOneWidget);
    expect(find.text('Manajemen'), findsNothing);

    await tester.tap(find.text('Informatika').first);
    await tester.pumpAndSettle();
    expect(find.text('Formulir pendaftaran'), findsOneWidget);
    expect(find.text('Persyaratan pendaftaran'), findsNothing);
    expect(find.text('Informatika'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lihat detail Informatika'));
    await tester.pumpAndSettle();
    expect(find.text('Persyaratan pendaftaran'), findsOneWidget);
    expect(find.text('Ijazah atau surat keterangan lulus'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Daftar program ini'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Daftar program ini'));
    await tester.pumpAndSettle();
    expect(find.text('Formulir pendaftaran'), findsOneWidget);
  });

  testWidgets('Admin dapat memeriksa pendaftaran dan mengelola periode', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(api: FakePmbApi()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'admin@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pendaftar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nadia Putri · Jalur Reguler'), findsOneWidget);
    final approveButton = find.text('Tandai diterima');
    await tester.ensureVisible(approveButton);
    await tester.tap(approveButton);
    await tester.pumpAndSettle();
    expect(find.text('Diterima'), findsOneWidget);

    await tester.tap(find.text('Kelola'));
    await tester.pumpAndSettle();
    expect(find.text('Nama periode pendaftaran'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(SwitchListTile),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('Pengiriman formulir dinonaktifkan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Simpan periode'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan periode'));
    await tester.pumpAndSettle();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pulih_bunda/features/auth/auth_provider.dart';
import 'package:pulih_bunda/features/profile/profile_screen.dart';
import 'package:pulih_bunda/features/sync/sync_service.dart';

class _FakeAuth extends AuthProvider {
  @override
  Future<void> updateName(String newName) async {
    name = newName;
    notifyListeners();
  }
}

Widget _app(AuthProvider auth) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<SyncService>.value(value: SyncService.instance),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    );

void main() {
  testWidgets('ubah nama menutup dialog tanpa memakai controller yang sudah dibuang', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _FakeAuth()
      ..name = 'Ibu QA'
      ..email = 'ibu@example.com'
      ..babyName = 'Aisyah QA';
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah Nama Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ibu QA Baru');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(auth.name, 'Ibu QA Baru');
    expect(find.text('Ibu QA Baru'), findsOneWidget);
  });

  testWidgets('dialog bayi dan kata sandi bisa dibatalkan tanpa error', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _FakeAuth()
      ..name = 'Ibu QA'
      ..email = 'ibu@example.com'
      ..babyName = 'Aisyah QA';
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aisyah QA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ubah Kata Sandi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Profil'), findsOneWidget);
  });
}

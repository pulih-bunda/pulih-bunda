import 'package:flutter_test/flutter_test.dart';
import 'package:pulih_bunda/core/format.dart';
import 'package:pulih_bunda/features/auth/auth_provider.dart';

void main() {
  test('fmtDate memakai nama bulan Indonesia', () {
    expect(fmtDate(DateTime(2026, 11, 10)), '10 November 2026');
  });

  test('addMonths menjaga akhir bulan', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 11, 15), 2), DateTime(2027, 1, 15));
  });

  test('isoDate berformat yyyy-MM-dd', () {
    expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
  });

  test('login akun demo admin dan user dengan email', () {
    for (final id in ['admin', 'user']) {
      final auth = AuthProvider();
      expect(auth.login(role: UserRole.ibu, email: '$id@pulihbunda.id', password: 'pulihbunda123'), isNull);
      expect(auth.loggedIn, isTrue);
      expect(auth.email, '$id@pulihbunda.id');
    }
  });

  test('login gagal dengan username, password salah, atau akun tak dikenal', () {
    final auth = AuthProvider();
    expect(auth.login(role: UserRole.ibu, email: 'admin', password: 'pulihbunda123'), isNotNull);
    expect(auth.login(role: UserRole.ibu, email: 'user', password: 'pulihbunda123'), isNotNull);
    expect(auth.login(role: UserRole.ibu, email: 'admin@pulihbunda.id', password: 'salah123'), isNotNull);
    expect(auth.login(role: UserRole.ibu, email: 'tidakada@email.com', password: 'pulihbunda123'), isNotNull);
    expect(auth.loggedIn, isFalse);
  });

  test('akun hasil daftar bisa login ulang', () {
    final auth = AuthProvider();
    expect(auth.registerAccount(name: 'Bunda', email: 'bunda@email.com', password: 'rahasia123'), isNull);
    expect(auth.registerAccount(name: 'Bunda', email: 'bunda@email.com', password: 'rahasia123'), isNotNull);
    expect(auth.login(role: UserRole.ibu, email: 'bunda@email.com', password: 'rahasia123'), isNull);
    expect(auth.name, 'Bunda');
  });
}

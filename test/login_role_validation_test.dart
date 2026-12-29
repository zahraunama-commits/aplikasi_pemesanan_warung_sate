import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/models/user_model.dart';
import 'package:flutter_kelompok_keren/screens/auth/login_page.dart';
import 'package:flutter_kelompok_keren/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService({required this.roleToReturn});

  final String roleToReturn;
  String? lastExpectedRole;
  int signOutCalls = 0;

  @override
  final ValueNotifier<bool> isCreatingProfile = ValueNotifier<bool>(false);

  @override
  final ValueNotifier<bool> isVerifyingLogin = ValueNotifier<bool>(false);

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
    String? expectedRole,
  }) async {
    lastExpectedRole = expectedRole;
    if (expectedRole != null && roleToReturn != expectedRole) {
      signOutCalls++;
      if (expectedRole == UserModel.roleCustomer &&
          roleToReturn == UserModel.roleAdmin) {
        throw const AuthFailure(
          'Akun ini adalah akun Admin. Silakan masuk melalui tab Login Admin.',
          code: 'role-mismatch-admin',
        );
      }
      if (expectedRole == UserModel.roleAdmin &&
          roleToReturn == UserModel.roleCustomer) {
        throw const AuthFailure(
          'Akun ini adalah akun Pelanggan. Silakan masuk melalui tab Login Pelanggan.',
          code: 'role-mismatch-customer',
        );
      }
    }

    return UserModel(
      uid: 'u1',
      nama: 'Pengguna Uji',
      email: email,
      role: roleToReturn,
    );
  }

  @override
  Future<UserModel> getUserProfile(String uid) async => UserModel(
        uid: uid,
        nama: 'Pengguna Uji',
        email: 'test@warungannie.com',
        role: roleToReturn,
      );

  @override
  Future<UserModel> registerCustomer({
    required String nama,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  void dispose() {
    isCreatingProfile.dispose();
    isVerifyingLogin.dispose();
  }
}

void main() {
  testWidgets(
      'Login mode Pelanggan menolak akun admin dan menampilkan pesan error persis',
      (tester) async {
    final authService = _FakeAuthService(roleToReturn: UserModel.roleAdmin);
    addTearDown(authService.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginPage(authService: authService)),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin@warungannie.com');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authService.lastExpectedRole, UserModel.roleCustomer);
    expect(authService.signOutCalls, 1);
    expect(
      find.text(
        'Akun ini adalah akun Admin. Silakan masuk melalui tab Login Admin.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Login mode Admin menolak akun customer dan menampilkan pesan error persis',
      (tester) async {
    final authService = _FakeAuthService(roleToReturn: UserModel.roleCustomer);
    addTearDown(authService.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginPage(authService: authService)),
    );

    // Pindah ke mode Login Admin.
    await tester.tap(find.textContaining('Masuk ke panel admin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'pelanggan@warungannie.com');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.text('Masuk ke Dasbor'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authService.lastExpectedRole, UserModel.roleAdmin);
    expect(authService.signOutCalls, 1);
    expect(
      find.text(
        'Akun ini adalah akun Pelanggan. Silakan masuk melalui tab Login Pelanggan.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Login berhasil tanpa error saat role sesuai mode login',
      (tester) async {
    final authService = _FakeAuthService(roleToReturn: UserModel.roleCustomer);
    addTearDown(authService.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginPage(authService: authService)),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'pelanggan@warungannie.com');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authService.lastExpectedRole, UserModel.roleCustomer);
    expect(authService.signOutCalls, 0);
    expect(find.textContaining('Silakan masuk melalui tab'), findsNothing);
  });
}

import 'dart:convert';

import '../services/clock.dart';
import '../services/preferences_store.dart';

enum AuthProviderKind { email, google }

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.provider,
    required this.createdAtUtc,
  });

  final String id;
  final String email;
  final String displayName;
  final AuthProviderKind provider;
  final DateTime createdAtUtc;

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'provider': provider.name,
        'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
      };

  static AuthUser? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final name = json['displayName'];
    final providerName = json['provider'];
    final created = json['createdAtUtc'];
    if (id is! String || email is! String || name is! String) return null;
    final provider = AuthProviderKind.values.firstWhere(
      (p) => p.name == providerName,
      orElse: () => AuthProviderKind.email,
    );
    final dt = created is String
        ? DateTime.tryParse(created)?.toUtc()
        : null;
    return AuthUser(
      id: id,
      email: email,
      displayName: name,
      provider: provider,
      createdAtUtc: dt ?? DateTime.utc(2026, 1, 1),
    );
  }
}

class AuthResult {
  const AuthResult({
    required this.success,
    this.user,
    this.errorKey,
  });

  final bool success;
  final AuthUser? user;
  final String? errorKey;
}

/// İleride Supabase Auth takmaya hazır kimlik doğrulama sözleşmesi.
abstract class AuthRepository {
  Future<AuthUser?> currentUser();

  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<AuthResult> signInWithGoogle();

  Future<void> signOut();

  Future<void> deleteAccount();
}

/// Yerel geliştirme ve testler için çalışan [AuthRepository] uygulaması.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.prefs,
    Clock? clock,
    AuthUser? initialUser,
  })  : _clock = clock ?? const SystemUtcClock(),
        _current = initialUser;

  static const _authUserKey = 'betakilit.auth_user';
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final PreferencesStore? prefs;
  final Clock _clock;
  final Map<String, _StoredAccount> _accounts = {};
  AuthUser? _current;

  @override
  Future<AuthUser?> currentUser() async {
    if (_current != null) return _current;
    final raw = await prefs?.getString(_authUserKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _current = AuthUser.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return _current;
  }

  @override
  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!_emailRegex.hasMatch(cleanEmail)) {
      return const AuthResult(success: false, errorKey: 'auth.errEmail');
    }
    if (password.length < 6) {
      return const AuthResult(success: false, errorKey: 'auth.errPassword');
    }
    if (_accounts.containsKey(cleanEmail)) {
      return const AuthResult(success: false, errorKey: 'auth.errExists');
    }

    final name = (displayName ?? '').trim().isNotEmpty
        ? displayName!.trim()
        : cleanEmail.split('@').first;
    final user = AuthUser(
      id: 'local-${cleanEmail.hashCode.abs()}',
      email: cleanEmail,
      displayName: name,
      provider: AuthProviderKind.email,
      createdAtUtc: _clock.now(),
    );
    _accounts[cleanEmail] = _StoredAccount(user: user, password: password);
    _current = user;
    await _persistUser(user);
    return AuthResult(success: true, user: user);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!_emailRegex.hasMatch(cleanEmail)) {
      return const AuthResult(success: false, errorKey: 'auth.errEmail');
    }
    if (password.length < 6) {
      return const AuthResult(success: false, errorKey: 'auth.errPassword');
    }

    final existing = _accounts[cleanEmail];
    if (existing != null) {
      if (existing.password != password) {
        return const AuthResult(success: false, errorKey: 'auth.errWrongPass');
      }
      _current = existing.user;
      await _persistUser(existing.user);
      return AuthResult(success: true, user: existing.user);
    }

    // Yerel mock kolaylığı: ilk kez girilen geçerli e-posta/şifre ile yerel hesap açılır.
    final user = AuthUser(
      id: 'local-${cleanEmail.hashCode.abs()}',
      email: cleanEmail,
      displayName: cleanEmail.split('@').first,
      provider: AuthProviderKind.email,
      createdAtUtc: _clock.now(),
    );
    _accounts[cleanEmail] = _StoredAccount(user: user, password: password);
    _current = user;
    await _persistUser(user);
    return AuthResult(success: true, user: user);
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    const email = 'tester.google@local.mock';
    final existing = _accounts[email];
    final user = existing?.user ??
        AuthUser(
          id: 'local-google-user',
          email: email,
          displayName: 'Google QA Tester',
          provider: AuthProviderKind.google,
          createdAtUtc: _clock.now(),
        );
    _accounts[email] = _StoredAccount(user: user, password: '');
    _current = user;
    await _persistUser(user);
    return AuthResult(success: true, user: user);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    await prefs?.remove(_authUserKey);
  }

  @override
  Future<void> deleteAccount() async {
    final email = _current?.email;
    if (email != null) {
      _accounts.remove(email);
    }
    _current = null;
    await prefs?.remove(_authUserKey);
    await prefs?.remove(PrefKeys.sessionSummary);
  }

  Future<void> _persistUser(AuthUser user) async {
    await prefs?.setString(_authUserKey, jsonEncode(user.toJson()));
  }
}

class _StoredAccount {
  const _StoredAccount({required this.user, required this.password});
  final AuthUser user;
  final String password;
}

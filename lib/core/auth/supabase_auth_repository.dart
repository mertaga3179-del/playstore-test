import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../services/preferences_store.dart';
import 'auth_repository.dart';

/// Gerçek Supabase Auth adaptörü (`AppConfig.isSupabaseConfigured == true` olduğunda aktif).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, {this.prefs});

  final sb.SupabaseClient _client;
  final PreferencesStore? prefs;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Future<AuthUser?> currentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _mapUser(user);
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
    try {
      final res = await _client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        return const AuthResult(success: false, errorKey: 'auth.errGeneric');
      }
      return AuthResult(success: true, user: _mapUser(user));
    } on sb.AuthException catch (e) {
      return AuthResult(success: false, errorKey: _mapAuthError(e));
    } catch (_) {
      return const AuthResult(success: false, errorKey: 'auth.errNetwork');
    }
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
    try {
      final name = (displayName ?? '').trim().isNotEmpty
          ? displayName!.trim()
          : cleanEmail.split('@').first;
      final res = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'display_name': name},
      );
      final user = res.user;
      if (user == null) {
        return const AuthResult(success: false, errorKey: 'auth.errGeneric');
      }
      return AuthResult(success: true, user: _mapUser(user));
    } on sb.AuthException catch (e) {
      return AuthResult(success: false, errorKey: _mapAuthError(e));
    } catch (_) {
      return const AuthResult(success: false, errorKey: 'auth.errNetwork');
    }
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    // TODO(Supabase OAuth): Google Cloud OAuth istemci kimliği ve deep-link
    // redirect URL (`com.betakilit.betakilit://login-callback`) yapılandırıldıktan
    // sonra `_client.auth.signInWithOAuth(sb.OAuthProvider.google)` bağlanacak.
    return const AuthResult(
      success: false,
      errorKey: 'auth.errGoogleNotConfigured',
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Ağ hatasında bile yerel oturum temizlenmeye devam eder.
    }
    await prefs?.remove(PrefKeys.sessionSummary);
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.rpc('delete_my_account');
    } catch (_) {
      // Sunucu bağlantısı yoksa yerel temizliği yine de tamamla;
      // canlı ortamda kullanıcıya yeniden deneme veya web sayfası sunulur.
    }
    await signOut();
  }

  AuthUser _mapUser(sb.User u) {
    final email = u.email ?? '';
    final metaName = u.userMetadata?['display_name'];
    final displayName = (metaName is String && metaName.trim().isNotEmpty)
        ? metaName.trim()
        : (email.contains('@') ? email.split('@').first : 'QA Tester');
    final providerStr = u.appMetadata['provider'];
    final provider = providerStr == 'google'
        ? AuthProviderKind.google
        : AuthProviderKind.email;
    return AuthUser(
      id: u.id,
      email: email,
      displayName: displayName,
      provider: provider,
      createdAtUtc:
          DateTime.tryParse(u.createdAt)?.toUtc() ?? DateTime.utc(2026, 1, 1),
    );
  }

  String _mapAuthError(sb.AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
      return 'auth.errWrongPass';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'auth.errExists';
    }
    if (msg.contains('email')) {
      return 'auth.errEmail';
    }
    return 'auth.errGeneric';
  }
}

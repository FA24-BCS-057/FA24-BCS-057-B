import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/votex_models.dart';
import '../network/votex_api_client.dart';
import '../storage/secure_storage.dart';

final secureStorageProvider = Provider<VotexSecureStorage>((_) => VotexSecureStorage());
final apiClientProvider = Provider<VotexApiClient>((_) => VotexApiClient());

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final VotexSecureStorage _storage;
  ThemeModeNotifier(this._storage) : super(ThemeMode.dark) {
    _load();
  }

  Future<void> _load() async {
    final isDark = await _storage.readDarkMode();
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final nextDark = state != ThemeMode.dark;
    state = nextDark ? ThemeMode.dark : ThemeMode.light;
    await _storage.saveDarkMode(nextDark);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref.watch(secureStorageProvider)),
);

class AuthState {
  final bool initialized;
  final bool loading;
  final VotexUserModel? user;
  final String? token;
  final String? error;
  final String? sandboxOtpPreview;

  const AuthState({
    this.initialized = false,
    this.loading = false,
    this.user,
    this.token,
    this.error,
    this.sandboxOtpPreview,
  });

  bool get isAuthenticated => user != null && token != null;

  AuthState copyWith({
    bool? initialized,
    bool? loading,
    VotexUserModel? user,
    bool clearUser = false,
    String? token,
    bool clearToken = false,
    String? error,
    bool clearError = false,
    String? sandboxOtpPreview,
  }) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      loading: loading ?? this.loading,
      user: clearUser ? null : (user ?? this.user),
      token: clearToken ? null : (token ?? this.token),
      error: clearError ? null : (error ?? this.error),
      sandboxOtpPreview: sandboxOtpPreview ?? this.sandboxOtpPreview,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final VotexApiClient _api;
  final VotexSecureStorage _storage;

  AuthNotifier(this._api, this._storage) : super(const AuthState());

  Future<void> restoreSession() async {
    final saved = await _storage.readToken();
    if (saved == null || saved.isEmpty) {
      state = state.copyWith(initialized: true);
      return;
    }
    _api.setToken(saved);
    try {
      final res = await _api.get('/auth/me');
      final user = VotexUserModel.fromJson(res['user'] as Map<String, dynamic>);
      state = state.copyWith(
        initialized: true,
        user: user,
        token: saved,
        clearError: true,
      );
    } catch (_) {
      await _storage.clearToken();
      _api.setToken(null);
      state = state.copyWith(initialized: true, clearUser: true, clearToken: true);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', {
        'email': email.trim(),
        'password': password,
      });
      final token = res['token'].toString();
      final user = VotexUserModel.fromJson(res['user'] as Map<String, dynamic>);
      _api.setToken(token);
      await _storage.saveToken(token);
      state = state.copyWith(
        initialized: true,
        loading: false,
        user: user,
        token: token,
      );
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> registerVoter({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String cnic,
    required int age,
    required String constituency,
    required String address,
    required String walletAddress,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/register', {
        'fullName': fullName,
        'email': email,
        'password': password,
        'phone': phone,
        'cnic': cnic,
        'age': age,
        'constituency': constituency,
        'address': address,
        'walletAddress': walletAddress,
      });
      final token = res['token'].toString();
      final user = VotexUserModel.fromJson(res['user'] as Map<String, dynamic>);
      final verif = res['verification'] as Map<String, dynamic>?;
      _api.setToken(token);
      await _storage.saveToken(token);
      state = state.copyWith(
        initialized: true,
        loading: false,
        user: user,
        token: token,
        sandboxOtpPreview: verif?['sandboxOtpPreview']?.toString(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyOtp(String code) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _api.post('/auth/verify-otp', {'code': code, 'purpose': 'email_verify'});
      await refreshMe();
      state = state.copyWith(loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<void> refreshMe() async {
    if (state.token == null) return;
    try {
      final res = await _api.get('/auth/me');
      final user = VotexUserModel.fromJson(res['user'] as Map<String, dynamic>);
      state = state.copyWith(user: user);
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {}
    _api.setToken(null);
    await _storage.clearToken();
    state = const AuthState(initialized: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
  ),
);

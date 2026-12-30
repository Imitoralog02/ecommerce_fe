import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/auth_providers.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_repositories.dart';
import 'dart:async';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../address/presentation/viewmodels/address_viewmodel.dart';
import '../../../wishlist/presentation/viewmodels/wishlist_viewmodel.dart';
import '../../../orders/presentation/viewmodels/order_viewmodel.dart';
import '../../../notifications/presentation/viewmodels/notification_viewmodel.dart';
import '../../../settings/presentation/viewmodels/settings_viewmodel.dart';
import '../../../settings/domain/services/profile_details.dart';
import '../../../home/presentation/viewmodels/home_viewmodel.dart';
import '../../../reviews/presentation/viewmodels/review_viewmodel.dart';
import '../../../returns/di/return_api_providers.dart';
export '../../di/auth_providers.dart';

enum AuthTab { login, register, forgot, reset }

enum AuthErrorCode {
  emailRequired,
  invalidEmail,
  resetFailed,
  invalidResetCode,
  fullNameRequired,
  weakPassword,
  passwordMismatch,
  termsRequired,
  registrationFailed,
  accountRequired,
  passwordRequired,
  loginFailed,
}

enum AuthSuccessCode {
  resetCodeSent,
  passwordResetComplete,
  registrationComplete,
}

class AuthState {
  final AuthTab currentTab;
  final String email;
  final String password;
  final String confirmPassword;
  final String resetCode;
  final String fullName;
  final bool rememberMe;
  final bool agreeToTerms;
  final bool isPasswordVisible;
  final bool isConfirmPasswordVisible;
  final bool isLoading;
  final bool isAuthenticated;
  final AuthErrorCode? errorCode;
  final AuthSuccessCode? successCode;

  const AuthState({
    this.currentTab = AuthTab.login,
    this.email = '',
    this.password = '',
    this.confirmPassword = '',
    this.resetCode = '',
    this.fullName = '',
    this.rememberMe = true,
    this.agreeToTerms = true,
    this.isPasswordVisible = false,
    this.isConfirmPasswordVisible = false,
    this.isLoading = false,
    this.isAuthenticated = false,
    this.errorCode,
    this.successCode,
  });

  bool get isLogin => currentTab == AuthTab.login;
  bool get isRegister => currentTab == AuthTab.register;
  bool get isForgot => currentTab == AuthTab.forgot;
  bool get isReset => currentTab == AuthTab.reset;

  AuthState copyWith({
    AuthTab? currentTab,
    String? email,
    String? password,
    String? confirmPassword,
    String? resetCode,
    String? fullName,
    bool? rememberMe,
    bool? agreeToTerms,
    bool? isPasswordVisible,
    bool? isConfirmPasswordVisible,
    bool? isLoading,
    bool? isAuthenticated,
    AuthErrorCode? errorCode,
    AuthSuccessCode? successCode,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AuthState(
      currentTab: currentTab ?? this.currentTab,
      email: email ?? this.email,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      resetCode: resetCode ?? this.resetCode,
      fullName: fullName ?? this.fullName,
      rememberMe: rememberMe ?? this.rememberMe,
      agreeToTerms: agreeToTerms ?? this.agreeToTerms,
      isPasswordVisible: isPasswordVisible ?? this.isPasswordVisible,
      isConfirmPasswordVisible:
          isConfirmPasswordVisible ?? this.isConfirmPasswordVisible,
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      successCode: clearSuccess ? null : (successCode ?? this.successCode),
    );
  }
}

class AuthViewModel extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repository = ref.read(authRepositoryProvider);
    if (repository is RemoteAuthRepository && repository.api.isAuthenticated) {
      Future.microtask(() => _loadProfile(repository));
    }
    return AuthState(
      isAuthenticated:
          repository is RemoteAuthRepository && repository.api.isAuthenticated,
    );
  }

  Future<void> restoreSession() async {
    final repository = ref.read(authRepositoryProvider);
    if (repository is! RemoteAuthRepository) return;
    await repository.api.restoreSession();
    if (!ref.mounted ||
        state.isLoading ||
        state.isAuthenticated == repository.api.isAuthenticated) {
      return;
    }
    state = state.copyWith(isAuthenticated: repository.api.isAuthenticated);
    _invalidateSessionData();
    if (repository.api.isAuthenticated) {
      unawaited(_loadProfile(repository));
    }
  }

  void switchTab(AuthTab tab) {
    state = state.copyWith(
      currentTab: tab,
      password: '',
      confirmPassword: '',
      resetCode: '',
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateEmail(String email) {
    state = state.copyWith(email: email, clearError: true);
  }

  void updatePassword(String password) {
    state = state.copyWith(password: password, clearError: true);
  }

  void updateResetCode(String code) {
    state = state.copyWith(resetCode: code, clearError: true);
  }

  void updateConfirmPassword(String confirmPassword) {
    state = state.copyWith(confirmPassword: confirmPassword, clearError: true);
  }

  void updateFullName(String fullName) {
    state = state.copyWith(fullName: fullName, clearError: true);
  }

  void toggleRememberMe() {
    state = state.copyWith(rememberMe: !state.rememberMe);
  }

  void toggleAgreeToTerms() {
    state = state.copyWith(agreeToTerms: !state.agreeToTerms);
  }

  void togglePasswordVisibility() {
    state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);
  }

  void toggleConfirmPasswordVisibility() {
    state = state.copyWith(
      isConfirmPasswordVisible: !state.isConfirmPasswordVisible,
    );
  }

  void logout() {
    final repository = ref.read(authRepositoryProvider);
    if (repository is RemoteAuthRepository) {
      unawaited(repository.logout().catchError((Object _) {}));
    }
    state = const AuthState();
    _invalidateSessionData();
  }

  void _invalidateSessionData() {
    if (!ref.mounted) return;
    ref.invalidate(cartViewModelProvider);
    ref.invalidate(addressViewModelProvider);
    ref.invalidate(wishlistViewModelProvider);
    ref.invalidate(orderViewModelProvider);
    ref.invalidate(notificationViewModelProvider);
    ref.invalidate(settingsViewModelProvider);
    ref.invalidate(homeViewModelProvider);
    ref.invalidate(reviewViewModelProvider);
    ref.invalidate(returnEligibilityProvider);
    ref.invalidate(returnHistoryProvider);
    ref.invalidate(returnDetailProvider);
    ref.invalidate(returnEvidenceProvider);
  }

  Future<void> _loadProfile(RemoteAuthRepository repository) async {
    final owner = repository.api.userId;
    final version = repository.api.sessionVersion;
    final settings = ref.read(settingsViewModelProvider.notifier);
    final revision = settings.profileRevision;
    try {
      final profile = await repository.profile();
      if (!ref.mounted ||
          owner == null ||
          repository.api.userId != owner ||
          repository.api.sessionVersion != version ||
          profile['id'] != owner ||
          !repository.api.isAuthenticated) {
        return;
      }
      final current = ref.read(settingsViewModelProvider.notifier);
      if (!identical(settings, current) ||
          current.profileRevision != revision) {
        return;
      }
      ref
          .read(settingsViewModelProvider.notifier)
          .showRemoteProfile(
            name: profile['fullName'] as String? ?? '',
            email: profile['email'] as String? ?? '',
            phone: profile['phone'] as String? ?? '',
            birthday: ProfileDetails.birthdayFromApi(profile['birthday']),
            gender: ProfileDetails.genderFromApi(profile['gender']),
          );
    } catch (_) {}
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    return emailRegex.hasMatch(email.trim());
  }

  Future<bool> submit() async {
    final email = state.email.trim();
    final password = state.password;

    if (state.currentTab == AuthTab.forgot) {
      if (email.isEmpty) {
        state = state.copyWith(errorCode: AuthErrorCode.emailRequired);
        return false;
      }
      if (!_isValidEmail(email)) {
        state = state.copyWith(errorCode: AuthErrorCode.invalidEmail);
        return false;
      }
      state = state.copyWith(
        isLoading: true,
        clearError: true,
        clearSuccess: true,
      );
      try {
        await ref
            .read(authRepositoryProvider)
            .requestPasswordReset(email: email);
      } catch (_) {
        state = state.copyWith(
          isLoading: false,
          errorCode: AuthErrorCode.resetFailed,
        );
        return false;
      }
      state = state.copyWith(
        currentTab: AuthTab.reset,
        isLoading: false,
        successCode: AuthSuccessCode.resetCodeSent,
      );
      return true;
    }

    if (state.currentTab == AuthTab.reset) {
      if (!RegExp(r'^[0-9]{8}$').hasMatch(state.resetCode.trim())) {
        state = state.copyWith(errorCode: AuthErrorCode.invalidResetCode);
        return false;
      }
      if (password.length < 8 ||
          !RegExp(r'[A-Z]').hasMatch(password) ||
          !RegExp(r'[a-z]').hasMatch(password) ||
          !RegExp(r'[0-9]').hasMatch(password)) {
        state = state.copyWith(errorCode: AuthErrorCode.weakPassword);
        return false;
      }
      if (state.confirmPassword != password) {
        state = state.copyWith(errorCode: AuthErrorCode.passwordMismatch);
        return false;
      }
      state = state.copyWith(
        isLoading: true,
        clearError: true,
        clearSuccess: true,
      );
      try {
        await ref
            .read(authRepositoryProvider)
            .confirmPasswordReset(
              email: email,
              code: state.resetCode.trim(),
              newPassword: password,
            );
      } on ApiException catch (error) {
        state = state.copyWith(
          isLoading: false,
          errorCode: error.status == 400
              ? AuthErrorCode.invalidResetCode
              : AuthErrorCode.resetFailed,
        );
        return false;
      } catch (_) {
        state = state.copyWith(
          isLoading: false,
          errorCode: AuthErrorCode.resetFailed,
        );
        return false;
      }
      state = state.copyWith(
        currentTab: AuthTab.login,
        password: '',
        confirmPassword: '',
        resetCode: '',
        isLoading: false,
        successCode: AuthSuccessCode.passwordResetComplete,
      );
      return true;
    }

    if (state.currentTab == AuthTab.register) {
      if (state.fullName.trim().isEmpty) {
        state = state.copyWith(errorCode: AuthErrorCode.fullNameRequired);
        return false;
      }
      if (email.isEmpty) {
        state = state.copyWith(errorCode: AuthErrorCode.emailRequired);
        return false;
      }
      if (!_isValidEmail(email)) {
        state = state.copyWith(errorCode: AuthErrorCode.invalidEmail);
        return false;
      }
      if (password.length < 8 ||
          !RegExp(r'[A-Z]').hasMatch(password) ||
          !RegExp(r'[a-z]').hasMatch(password) ||
          !RegExp(r'[0-9]').hasMatch(password)) {
        state = state.copyWith(errorCode: AuthErrorCode.weakPassword);
        return false;
      }
      if (state.confirmPassword != password) {
        state = state.copyWith(errorCode: AuthErrorCode.passwordMismatch);
        return false;
      }
      if (!state.agreeToTerms) {
        state = state.copyWith(errorCode: AuthErrorCode.termsRequired);
        return false;
      }

      state = state.copyWith(
        isLoading: true,
        clearError: true,
        clearSuccess: true,
      );
      try {
        await ref
            .read(authRepositoryProvider)
            .register(
              fullName: state.fullName.trim(),
              email: email,
              password: password,
            );
      } catch (_) {
        state = state.copyWith(
          isLoading: false,
          errorCode: AuthErrorCode.registrationFailed,
        );
        return false;
      }
      state = state.copyWith(
        isLoading: false,
        currentTab: AuthTab.login,
        successCode: AuthSuccessCode.registrationComplete,
        password: '',
        confirmPassword: '',
      );
      return true;
    }

    // Login mode
    if (email.isEmpty) {
      state = state.copyWith(errorCode: AuthErrorCode.accountRequired);
      return false;
    }
    if (!_isValidEmail(email)) {
      state = state.copyWith(errorCode: AuthErrorCode.invalidEmail);
      return false;
    }
    if (password.isEmpty) {
      state = state.copyWith(errorCode: AuthErrorCode.passwordRequired);
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorCode: AuthErrorCode.loginFailed,
      );
      return false;
    }
    state = state.copyWith(isLoading: false, isAuthenticated: true);
    _invalidateSessionData();
    final repository = ref.read(authRepositoryProvider);
    if (repository is RemoteAuthRepository) {
      await _loadProfile(repository);
    }
    return true;
  }
}

final authViewModelProvider = NotifierProvider<AuthViewModel, AuthState>(() {
  return AuthViewModel();
});

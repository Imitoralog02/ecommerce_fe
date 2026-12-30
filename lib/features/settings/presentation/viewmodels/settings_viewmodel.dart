import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/di/auth_providers.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../di/settings_providers.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/services/profile_details.dart';

class SettingsViewModel extends Notifier<UserSettings> {
  int _profileRevision = 0;
  int get profileRevision => _profileRevision;
  @override
  UserSettings build() => ref.read(settingsRepositoryProvider).load();

  void showRemoteProfile({
    required String name,
    required String email,
    required String phone,
    String birthday = '',
    String gender = '',
  }) {
    _profileRevision++;
    state = state.copyWith(
      profile: state.profile.copyWith(
        name: name,
        email: email,
        phone: phone,
        birthday: birthday,
        gender: gender,
      ),
    );
  }

  void _save(UserSettings next) {
    ref.read(settingsRepositoryProvider).save(next);
    state = next;
  }

  Future<void> updateProfile(
    UserProfile profile, {
    String? expectedOwnerId,
    int? expectedSessionVersion,
  }) async {
    final auth = ref.read(authRepositoryProvider);
    if (auth is RemoteAuthRepository) {
      final owner = auth.api.userId;
      final version = auth.api.sessionVersion;
      if (owner == null ||
          !auth.api.isAuthenticated ||
          (expectedOwnerId != null && owner != expectedOwnerId) ||
          (expectedSessionVersion != null &&
              version != expectedSessionVersion)) {
        throw StateError('Phiên đăng nhập đã thay đổi');
      }
      final revision = ++_profileRevision;
      final updated = await auth.updateProfile(
        fullName: profile.name,
        phone: profile.phone,
        birthday: ProfileDetails.birthdayForApi(profile.birthday),
        gender: ProfileDetails.genderForApi(profile.gender),
      );
      if (!ref.mounted ||
          revision != _profileRevision ||
          auth.api.userId != owner ||
          auth.api.sessionVersion != version ||
          updated['id'] != owner ||
          !auth.api.isAuthenticated) {
        throw StateError('Phiên đăng nhập đã thay đổi');
      }
      profile = profile.copyWith(
        name: updated['fullName'] as String? ?? profile.name,
        phone: updated['phone'] as String? ?? profile.phone,
        email: updated['email'] as String? ?? state.profile.email,
        birthday: ProfileDetails.birthdayFromApi(updated['birthday']),
        gender: ProfileDetails.genderFromApi(updated['gender']),
      );
      // The server owns remote profile data. Do not rewrite unscoped legacy keys.
      state = state.copyWith(profile: profile);
      return;
    }
    _save(state.copyWith(profile: profile));
  }

  void setLanguage(String languageCode) {
    if (languageCode != 'vi' && languageCode != 'en') return;
    _save(state.copyWith(languageCode: languageCode));
  }

  void setBiometrics(bool value) =>
      _save(state.copyWith(enableBiometrics: value));
  void setTwoFactor(bool value) =>
      _save(state.copyWith(enableTwoFactor: value));
  void setOrderNotifications(bool value) =>
      _save(state.copyWith(notifyOrders: value));
  void setPromotionNotifications(bool value) =>
      _save(state.copyWith(notifyPromotions: value));
  void setStylistNotifications(bool value) =>
      _save(state.copyWith(notifyStylist: value));
}

final settingsViewModelProvider =
    NotifierProvider<SettingsViewModel, UserSettings>(SettingsViewModel.new);

import 'dart:async';
import 'dart:convert';

import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/network/remote_repositories.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/settings/data/repositories/shared_preferences_settings_repository.dart';
import 'package:ecommerce_fe/features/settings/di/settings_providers.dart';
import 'package:ecommerce_fe/features/settings/domain/entities/user_settings.dart';
import 'package:ecommerce_fe/features/settings/domain/services/profile_details.dart';
import 'package:ecommerce_fe/features/settings/presentation/viewmodels/settings_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Storage implements SessionStorage {
  String? refresh;
  @override
  Future<String?> readRefresh() async => refresh;
  @override
  Future<void> writeRefresh(String? token) async => refresh = token;
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _edit = UserProfile(
  name: 'Lan',
  email: 'a@example.test',
  phone: '0901234567',
  birthday: '29/02/2000',
  gender: 'Nữ',
);
Map<String, Object?> _profile(String id) => {
  'id': id,
  'fullName': 'User $id',
  'email': '${id.toLowerCase()}@example.test',
  'phone': '',
  'birthday': id == 'A' ? '2000-02-29' : '1995-12-31',
  'gender': id == 'A' ? 'FEMALE' : 'MALE',
};

Future<(ApiClient, ProviderContainer, SharedPreferences)> _setup(
  Future<http.Response> Function(http.Request request) extra,
) async {
  SharedPreferences.setMockInitialValues({
    'settings_profile_birthday': '04/09/1995',
    'settings_profile_gender': 'Khác',
    'demo_wallet_v1_user_A': 'wallet-A-sentinel',
    'demo_wallet_v1_user_B': 'wallet-B-sentinel',
  });
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(
    baseUrl: 'http://example.test/api/v1',
    storage: _Storage(),
    client: MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        final email = (jsonDecode(request.body) as Map)['email'] as String;
        final owner = email.startsWith('b') ? 'B' : 'A';
        return _json({
          'accessToken': 'access-$owner',
          'refreshToken': 'refresh-$owner',
          'user': {'id': owner},
        });
      }
      return extra(request);
    }),
  );
  await api.authenticate('/auth/login', {
    'email': 'a@example.test',
    'password': 'fixture',
  });
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(RemoteAuthRepository(api)),
      settingsRepositoryProvider.overrideWithValue(
        SharedPreferencesSettingsRepository(prefs, remoteProfile: true),
      ),
    ],
  );
  addTearDown(container.dispose);
  return (api, container, prefs);
}

Future<void> _settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'an old profile read cannot overwrite a newer successful save in the same session',
    () async {
      final pending = Completer<http.Response>();
      final entered = Completer<void>();
      final (_, container, _) = await _setup((request) async {
        if (request.method == 'GET') {
          entered.complete();
          return pending.future;
        }
        return _json({..._profile('A'), 'birthday': '2002-02-02'});
      });
      container.read(authViewModelProvider);
      await entered.future;
      await container
          .read(settingsViewModelProvider.notifier)
          .updateProfile(_edit);
      expect(
        container.read(settingsViewModelProvider).profile.birthday,
        '02/02/2002',
      );
      pending.complete(_json(_profile('A')));
      await _settle();
      expect(
        container.read(settingsViewModelProvider).profile.birthday,
        '02/02/2002',
      );
    },
  );

  test(
    'date and gender codec uses calendar dates and explicit nullable enum values',
    () {
      expect(ProfileDetails.birthdayForApi('29/02/2000'), '2000-02-29');
      expect(ProfileDetails.birthdayFromApi('2000-02-29'), '29/02/2000');
      expect(ProfileDetails.birthdayForApi(''), isNull);
      expect(ProfileDetails.birthdayFromApi(null), '');
      expect(ProfileDetails.genderForApi('Nữ'), 'FEMALE');
      expect(ProfileDetails.genderForApi('Nam'), 'MALE');
      expect(ProfileDetails.genderFromApi('OTHER'), 'Khác');
      expect(ProfileDetails.genderForApi(''), isNull);
      expect(ProfileDetails.genderFromApi(null), '');
      for (final value in [
        '29/02/2001',
        '31/04/2000',
        '01/13/2000',
        '1/1/2000',
        '2000-01-01',
        '01/01/2999',
      ]) {
        expect(
          () => ProfileDetails.birthdayForApi(value),
          throwsFormatException,
          reason: value,
        );
      }
      expect(
        () => ProfileDetails.genderForApi('invalid'),
        throwsFormatException,
      );
    },
  );

  test(
    'remote save sends API details and uses response without touching legacy local data or wallets',
    () async {
      final (_, container, prefs) = await _setup((request) async {
        expect(request.method, 'PUT');
        final body = jsonDecode(request.body) as Map;
        expect(body['birthday'], '2000-02-29');
        expect(body['gender'], 'FEMALE');
        return _json({..._profile('A'), 'fullName': 'Server normalized name'});
      });
      await container
          .read(settingsViewModelProvider.notifier)
          .updateProfile(_edit);
      final value = container.read(settingsViewModelProvider).profile;
      expect(value.name, 'Server normalized name');
      expect(value.birthday, '29/02/2000');
      expect(value.gender, 'Nữ');
      expect(prefs.getString('settings_profile_birthday'), '04/09/1995');
      expect(prefs.getString('settings_profile_gender'), 'Khác');
      expect(prefs.getString('demo_wallet_v1_user_A'), 'wallet-A-sentinel');
      expect(prefs.getString('demo_wallet_v1_user_B'), 'wallet-B-sentinel');
    },
  );

  test(
    'clear details sends null and a new repository never imports ownerless legacy values',
    () async {
      final (_, container, prefs) = await _setup((request) async {
        final body = jsonDecode(request.body) as Map;
        expect(body['birthday'], isNull);
        expect(body['gender'], isNull);
        return _json({..._profile('A'), 'birthday': null, 'gender': null});
      });
      expect(container.read(settingsViewModelProvider).profile.birthday, '');
      await container
          .read(settingsViewModelProvider.notifier)
          .updateProfile(_edit.copyWith(birthday: '', gender: ''));
      expect(container.read(settingsViewModelProvider).profile.gender, '');
      expect(
        SharedPreferencesSettingsRepository(
          prefs,
          remoteProfile: true,
        ).load().profile.birthday,
        '',
      );
      expect(prefs.getString('settings_profile_birthday'), '04/09/1995');
    },
  );

  test(
    'invalid date never reaches API and server failure keeps the visible profile',
    () async {
      var writes = 0;
      final (_, container, _) = await _setup((request) async {
        writes++;
        return _json({'message': 'offline'}, 503);
      });
      final notifier = container.read(settingsViewModelProvider.notifier);
      notifier.showRemoteProfile(
        name: 'Old',
        email: '',
        phone: '',
        birthday: '01/01/2000',
        gender: 'Nam',
      );
      await expectLater(
        notifier.updateProfile(_edit.copyWith(birthday: '31/02/2000')),
        throwsFormatException,
      );
      expect(writes, 0);
      await expectLater(
        notifier.updateProfile(_edit),
        throwsA(isA<ApiException>()),
      );
      expect(container.read(settingsViewModelProvider).profile.name, 'Old');
      expect(container.read(settingsViewModelProvider).profile.gender, 'Nam');
    },
  );

  test(
    'a delayed save from an older session cannot overwrite a relogin to the same account',
    () async {
      final pending = Completer<http.Response>();
      final entered = Completer<void>();
      final (api, container, _) = await _setup((request) {
        entered.complete();
        return pending.future;
      });
      final save = container
          .read(settingsViewModelProvider.notifier)
          .updateProfile(_edit);
      final rejected = expectLater(
        save,
        throwsA(
          isA<ApiException>().having(
            (error) => error.status,
            'stale session',
            401,
          ),
        ),
      );
      await entered.future;
      await api.clearSession();
      await api.authenticate('/auth/login', {
        'email': 'a@example.test',
        'password': 'fixture',
      });
      pending.complete(_json(_profile('A')));
      await rejected;
      expect(container.read(settingsViewModelProvider).profile.birthday, '');
    },
  );

  test(
    'a form opened for A cannot submit its values to B after an account switch',
    () async {
      var writes = 0;
      final (api, container, _) = await _setup((request) async {
        writes++;
        return _json(_profile('B'));
      });
      final oldVersion = api.sessionVersion;
      await api.authenticate('/auth/login', {
        'email': 'b@example.test',
        'password': 'fixture',
      });
      await expectLater(
        container
            .read(settingsViewModelProvider.notifier)
            .updateProfile(
              _edit,
              expectedOwnerId: 'A',
              expectedSessionVersion: oldVersion,
            ),
        throwsStateError,
      );
      expect(writes, 0);
    },
  );

  test(
    'late profile A cannot replace B after a successful account switch',
    () async {
      final pending = Completer<http.Response>();
      final entered = Completer<void>();
      final (_, container, _) = await _setup((request) async {
        if (request.headers['authorization'] == 'Bearer access-A') {
          if (!entered.isCompleted) entered.complete();
          return pending.future;
        }
        return _json(_profile('B'));
      });
      final auth = container.read(authViewModelProvider.notifier);
      await entered.future;
      auth.updateEmail('b@example.test');
      auth.updatePassword('fixture');
      expect(await auth.submit(), isTrue);
      expect(
        container.read(settingsViewModelProvider).profile.birthday,
        '31/12/1995',
      );
      pending.complete(_json(_profile('A')));
      await _settle();
      expect(container.read(settingsViewModelProvider).profile.gender, 'Nam');
    },
  );

  test(
    'logout clears profile immediately and slow server logout cannot invalidate the next login',
    () async {
      final logout = Completer<http.Response>();
      final (_, container, _) = await _setup((request) async {
        if (request.url.path.endsWith('/auth/logout')) return logout.future;
        return _json(
          _profile(
            request.headers['authorization'] == 'Bearer access-A' ? 'A' : 'B',
          ),
        );
      });
      final auth = container.read(authViewModelProvider.notifier);
      await _settle();
      expect(container.read(settingsViewModelProvider).profile.gender, 'Nữ');
      auth.logout();
      expect(container.read(settingsViewModelProvider).profile.birthday, '');
      auth.updateEmail('b@example.test');
      auth.updatePassword('fixture');
      expect(await auth.submit(), isTrue);
      logout.complete(http.Response('', 204));
      await _settle();
      expect(
        container.read(settingsViewModelProvider).profile.birthday,
        '31/12/1995',
      );
      expect(container.read(authViewModelProvider).isAuthenticated, isTrue);
    },
  );
}

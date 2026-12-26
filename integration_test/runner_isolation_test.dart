import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Run through tools/run-android-integration.ps1, never plain flutter test on a
// device with the normal app installed. This probe does not call any backend.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('QA package writes preferences and secure storage in isolation', (
    tester,
  ) async {
    const marker = 'qa-runner-probe-only';
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('native_runner_probe', marker);
    const secure = FlutterSecureStorage();
    await secure.write(key: 'native_runner_probe', value: marker);
    expect(preferences.getString('native_runner_probe'), marker);
    expect(await secure.read(key: 'native_runner_probe'), marker);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Text('NÉORA QA — runner isolation')),
      ),
    );
    expect(find.text('NÉORA QA — runner isolation'), findsOneWidget);
    binding.reportData = {'probe': 'isolated-local-storage', 'backendCalls': 0};
    expect(
      const bool.fromEnvironment('NATIVE_RUNNER_FORCE_FAILURE'),
      isFalse,
      reason:
          'Intentional failure probe verifies safe cleanup on test failure.',
    );
  });
}

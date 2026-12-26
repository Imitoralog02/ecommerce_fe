import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/features/auth/presentation/viewmodels/auth_viewmodel.dart';
import 'package:ecommerce_fe/features/auth/presentation/views/auth_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('registration checkbox and label each toggle terms once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authViewModelProvider.notifier).switchTab(AuthTab.register);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    expect(container.read(authViewModelProvider).agreeToTerms, isTrue);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(
      container.read(authViewModelProvider).agreeToTerms,
      isFalse,
      reason: 'One checkbox tap should deselect initial consent',
    );
    final label = find.byWidgetPredicate(
      (w) =>
          w is RichText && w.text.toPlainText().startsWith('Tôi đồng ý với '),
    );
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(
      container.read(authViewModelProvider).agreeToTerms,
      isTrue,
      reason: 'One label tap should select consent',
    );
  });
}

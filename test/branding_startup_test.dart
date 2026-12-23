import 'dart:async';

import 'package:ecommerce_fe/core/widgets/neora_launch_screen.dart';
import 'package:ecommerce_fe/features/navigation/presentation/views/main_nav_screen.dart';
import 'package:ecommerce_fe/features/onboarding/di/onboarding_providers.dart';
import 'package:ecommerce_fe/features/onboarding/presentation/views/onboarding_screen.dart';
import 'package:ecommerce_fe/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final seenOnboarding in [false, true]) {
    testWidgets(
      'branded launch immediately follows saved onboarding=$seenOnboarding',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final preferencesReady = Completer<bool>();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              hasSeenOnboardingProvider.overrideWith(
                (ref) => preferencesReady.future,
              ),
            ],
            child: const NeoraApp(),
          ),
        );
        expect(find.byType(NeoraLaunchScreen), findsOneWidget);
        expect(find.bySemanticsLabel('Đang khởi động NÉORA'), findsOneWidget);
        preferencesReady.complete(seenOnboarding);
        await tester.pump();
        await tester.pump();
        expect(find.byType(NeoraLaunchScreen), findsNothing);
        expect(
          seenOnboarding
              ? find.byType(MainNavScreen)
              : find.byType(OnboardingScreen),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        // Let the destination screen finish its own mock catalog request.
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

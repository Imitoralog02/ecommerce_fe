import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Matches the native launch screen while local startup preferences load.
class NeoraLaunchScreen extends StatelessWidget {
  const NeoraLaunchScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(
      child: Semantics(
        label: 'Đang khởi động NÉORA',
        liveRegion: true,
        image: true,
        child: ExcludeSemantics(
          child: Image.asset(
            'assets/branding/neora-launch-lockup.png',
            width: 216,
            height: 216,
            fit: BoxFit.contain,
          ),
        ),
      ),
    ),
  );
}

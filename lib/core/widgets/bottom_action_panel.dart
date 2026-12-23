import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fixed actions placed in Scaffold.bottomNavigationBar, clear of system UI.
class BottomActionPanel extends StatelessWidget {
  const BottomActionPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: child,
        ),
      ),
    ),
  );
}

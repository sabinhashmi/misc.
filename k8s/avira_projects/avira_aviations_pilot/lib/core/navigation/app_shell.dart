import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/navigation/connectivity_banner.dart';

/// The authenticated app shell.
///
/// Owns only the canvas background and the bottom navigation bar.
/// Each screen manages its own AviAppBar (or custom header).
class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(bottom: false, child: child),
          bottomNavigationBar: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConnectivityBanner(),
              AppNavBar(),
            ],
          ),
        ),
      ),
    );
  }
}

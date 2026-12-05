import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:avira_aviations/core/design_system/design_system.dart';

/// Streams the device's connectivity. Emits `true` when at least one
/// transport (wifi, mobile, ethernet, vpn) is available, `false` otherwise.
final connectivityProvider = StreamProvider<bool>((ref) {
  final controller = StreamController<bool>();
  late final StreamSubscription sub;

  Future<void> emit(List<ConnectivityResult> results) async {
    final online = results.any((r) => r != ConnectivityResult.none);
    if (!controller.isClosed) controller.add(online);
  }

  sub = Connectivity().onConnectivityChanged.listen(emit);
  Connectivity().checkConnectivity().then(emit);

  ref.onDispose(() {
    sub.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Slim banner pinned above the navigation bar when the device is offline.
/// Stays out of the way when connectivity is healthy.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityProvider).maybeWhen(
          data: (v) => v,
          orElse: () => true,
        );
    if (online) return const SizedBox.shrink();
    return Material(
      color: AppColors.error,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(LucideIcons.wifiOff,
                  size: 16, color: Colors.white),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'You\'re offline. Live updates paused.',
                style: AppTextStyles.caption.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

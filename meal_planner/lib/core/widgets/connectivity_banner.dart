import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';

/// Persistent offline banner shown as a [MaterialBanner] inside the nearest
/// [Scaffold]. Sits below the AppBar so it never covers titles or buttons.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _OfflineBannerListener(
      isOffline: ref.watch(isOfflineProvider),
      child: child,
    );
  }
}

/// Body of a root [Scaffold] without an AppBar. There the offline banner
/// already clears the status bar, so the content must not do it again.
class OfflineBannerBody extends ConsumerWidget {
  const OfflineBannerBody({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: ref.watch(isOfflineProvider),
      child: child,
    );
  }
}

class _OfflineBannerListener extends StatefulWidget {
  const _OfflineBannerListener({required this.isOffline, required this.child});

  final bool isOffline;
  final Widget child;

  @override
  State<_OfflineBannerListener> createState() => _OfflineBannerListenerState();
}

class _OfflineBannerListenerState extends State<_OfflineBannerListener> {
  @override
  void didUpdateWidget(covariant _OfflineBannerListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOffline == widget.isOffline) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBanner());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBanner());
  }

  void _syncBanner() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.clearMaterialBanners();
    if (widget.isOffline) {
      final theme = Theme.of(context);
      final foreground = theme.colorScheme.onError;
      messenger.showMaterialBanner(
        MaterialBanner(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
          leading: Icon(Icons.wifi_off, color: foreground, size: 18),
          backgroundColor: theme.colorScheme.error,
          content: Text(
            context.l10n.noConnection,
            style: theme.textTheme.bodySmall?.copyWith(color: foreground),
          ),
          actions: const [SizedBox.shrink()],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

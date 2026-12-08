import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../services/app_error_mapper.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'aqentra_button.dart';
import 'aqentra_logo.dart';

/// Full-screen loading & recovery screen displayed when Aqentra encounters
/// network loss during startup or initial load before cached data is available.
class AqentraNetworkLossScreen extends StatelessWidget {
  final bool isReconnecting;
  final String? message;
  final VoidCallback onRetry;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  const AqentraNetworkLossScreen({
    super.key,
    required this.isReconnecting,
    required this.onRetry,
    this.message,
    this.secondaryLabel,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return Scaffold(
      key: const Key('network_loss_screen'),
      backgroundColor: canvasColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AqentraLogo(
                    iconSize: 28,
                    fontSize: 22,
                    useAppIcon: true,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: borderColor, width: 1.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: isReconnecting
                                ? AppColors.blurple.withValues(alpha: 0.14)
                                : AppColors.coral.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: isReconnecting
                              ? const SizedBox(
                                  key: Key('network_reconnecting_spinner'),
                                  width: 30,
                                  height: 30,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.blurple,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.wifi_off_rounded,
                                  size: 34,
                                  color: AppColors.coral,
                                ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          isReconnecting
                              ? 'Reconnecting to Aqentra…'
                              : 'Connection Lost',
                          textAlign: TextAlign.center,
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isReconnecting
                              ? 'Checking your internet signal and syncing campus data…'
                              : (message ?? AppErrorMapper.offlineMessage),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13.5,
                            height: 1.45,
                            color: mutedText,
                          ),
                        ),
                        const SizedBox(height: 22),
                        AqentraButton(
                          key: const Key('network_retry_button'),
                          label: isReconnecting
                              ? 'Reconnecting…'
                              : 'Retry Connection',
                          icon: isReconnecting ? null : Icons.refresh_rounded,
                          isLoading: isReconnecting,
                          isFullWidth: true,
                          isTactile: true,
                          onPressed: isReconnecting ? null : onRetry,
                        ),
                        if (secondaryLabel != null &&
                            onSecondaryTap != null &&
                            !isReconnecting) ...[
                          const SizedBox(height: 10),
                          AqentraButton(
                            key: const Key('network_secondary_button'),
                            label: secondaryLabel!,
                            variant: ButtonVariant.ghost,
                            isFullWidth: true,
                            isTactile: false,
                            onPressed: onSecondaryTap,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Branded loading state shown while initial Supabase sync is in progress
/// and local lists are still empty.
class AqentraLoadingStateView extends StatelessWidget {
  final String label;

  const AqentraLoadingStateView({
    super.key,
    this.label = 'Loading campus data…',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final placeholderColor = isDark
        ? AppColors.darkBorder.withValues(alpha: 0.65)
        : AppColors.slateExtraLight;

    return Center(
      key: const Key('aqentra_loading_state'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.blurple),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < 2; i++) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: placeholderColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: placeholderColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: placeholderColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 180,
                      decoration: BoxDecoration(
                        color: placeholderColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Reusable error card with a tactile Retry button when initial sync or fetch fails.
class AqentraErrorStateCard extends StatelessWidget {
  final String title;
  final String message;
  final bool isOffline;
  final bool isRetrying;
  final VoidCallback onRetry;

  const AqentraErrorStateCard({
    super.key,
    this.title = 'Unable to Load Content',
    required this.message,
    this.isOffline = false,
    this.isRetrying = false,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return Center(
      key: const Key('aqentra_error_state'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isOffline
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline_rounded,
                    size: 28,
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isOffline ? 'No Internet Connection' : title,
                  textAlign: TextAlign.center,
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13,
                    height: 1.4,
                    color: mutedText,
                  ),
                ),
                const SizedBox(height: 18),
                AqentraButton(
                  key: const Key('error_state_retry_button'),
                  label: isRetrying ? 'Reconnecting…' : 'Try Again',
                  icon: isRetrying ? null : Icons.refresh_rounded,
                  isLoading: isRetrying,
                  isFullWidth: true,
                  isTactile: true,
                  onPressed: isRetrying ? null : onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// App-wide shell wrapper placed inside [MaterialApp.builder].
/// Surfaces:
/// 1. Full-screen [AqentraNetworkLossScreen] if an authenticated user is offline
///    with zero loaded data (outside Splash/Auth routes).
/// 2. Top live Reconnecting / Offline / Back-Online status bar when cached data
///    is already on screen so users never lose their current work.
/// 3. Bottom dismissible alert bar when an optimistic background write fails.
class AqentraConnectivityShell extends StatelessWidget {
  final Widget child;

  const AqentraConnectivityShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.maybeOf(context);
    if (appState == null) return child;

    final showTopOffline = appState.isOffline;
    final showTopReconnected = !appState.isOffline && appState.justReconnected;
    final actionErr = appState.actionErrorMessage;

    if (!showTopOffline && !showTopReconnected && actionErr == null) {
      return child;
    }

    // If user is authenticated, offline, and has zero cached campus data yet,
    // present the dedicated full-screen Network Loss / Reconnecting screen.
    final showFullScreenOverlay =
        appState.isOffline &&
        appState.currentUser != null &&
        !appState.hasLoadedAnyData &&
        !(appState.currentUser?.isAdmin ?? false);

    if (showFullScreenOverlay) {
      return AqentraNetworkLossScreen(
        isReconnecting: appState.isSyncing,
        message: appState.syncError,
        onRetry: () => appState.retryConnection(),
      );
    }

    return Column(
      children: [
        if (showTopOffline)
          _OfflineStatusBanner(
            isReconnecting: appState.isSyncing,
            onRetry: () => appState.retryConnection(),
          )
        else if (showTopReconnected)
          _ReconnectedBanner(
            onDismiss: appState.dismissReconnectedNotice,
          ),
        Expanded(
          child: Stack(
            children: [
              child,
              if (actionErr != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: _ActionWriteErrorToast(
                    message: actionErr,
                    onRetry: () {
                      appState.clearActionError();
                      appState.retryConnection();
                    },
                    onDismiss: appState.clearActionError,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfflineStatusBanner extends StatelessWidget {
  final bool isReconnecting;
  final VoidCallback onRetry;

  const _OfflineStatusBanner({
    required this.isReconnecting,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isReconnecting ? AppColors.blurple : AppColors.coral;
    return Material(
      key: Key(
        isReconnecting
            ? 'global_reconnecting_banner'
            : 'global_offline_banner',
      ),
      color: bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              if (isReconnecting)
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isReconnecting
                      ? 'Connection lost · Reconnecting…'
                      : 'No internet · Showing saved campus data',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!isReconnecting)
                InkWell(
                  key: const Key('global_offline_retry_button'),
                  onTap: onRetry,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReconnectedBanner extends StatelessWidget {
  final VoidCallback onDismiss;

  const _ReconnectedBanner({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('global_reconnected_banner'),
      color: AppColors.emerald,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: onDismiss,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_rounded, size: 15, color: Colors.white),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Back online · Campus feed synced',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionWriteErrorToast extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _ActionWriteErrorToast({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      key: const Key('global_action_error_banner'),
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      color: isDark ? AppColors.darkCardBg : AppColors.obsidian,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.coral.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: AppColors.coral,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  color: AppColors.blurple,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.only(left: 4),
              icon: const Icon(
                Icons.close_rounded,
                size: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

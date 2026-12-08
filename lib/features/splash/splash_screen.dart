import 'package:flutter/material.dart';
import '../../core/services/app_error_mapper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/aqentra_logo.dart';
import '../../core/widgets/network_status_widgets.dart';
import '../../state/app_state.dart';

class SplashScreen extends StatefulWidget {
  final Duration animationDuration;
  final Duration totalDelay;
  final void Function(String route)? onNavigate;

  const SplashScreen({
    super.key,
    this.animationDuration = const Duration(milliseconds: 500),
    this.totalDelay = const Duration(milliseconds: 550),
    this.onNavigate,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _subtitleFade;
  late final Animation<double> _spinnerFade;
  String? _startupNetworkError;
  bool _isRetryingStartup = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    );

    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.25, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _subtitleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.75, curve: Curves.easeIn),
    );

    _spinnerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.65, 1.0, curve: Curves.easeIn),
    );

    _controller.forward();
    _resolveNavigation();
  }

  void _navigateOut(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  Future<void> _retryStartup() async {
    if (_isRetryingStartup) return;
    setState(() {
      _isRetryingStartup = true;
    });
    final appState = AqentraScope.of(context);
    final reachable = await appState.retryConnection();
    if (!mounted) return;
    if (!reachable) {
      setState(() {
        _isRetryingStartup = false;
        _startupNetworkError = appState.syncError ?? AppErrorMapper.offlineMessage;
      });
      return;
    }
    setState(() {
      _startupNetworkError = null;
      _isRetryingStartup = false;
    });
    await _resolveNavigation(skipDelay: true);
  }

  Future<void> _resolveNavigation({bool skipDelay = false}) async {
    if (!skipDelay) {
      await Future.delayed(widget.totalDelay);
    }
    if (!mounted) return;

    final appState = AqentraScope.of(context);
    final authUser = appState.authRepo.currentAuthUser;
    final activeUserId = appState.currentUserId ?? authUser?.id;

    if (activeUserId != null &&
        appState.currentUser == null &&
        appState.authRepo.isConnected) {
      try {
        final fetched = await appState.authRepo
            .fetchProfile(activeUserId, rethrowOnError: true)
            .timeout(const Duration(seconds: 4));
        if (fetched != null) {
          appState.currentUser = fetched;
          appState.currentUserId = fetched.id;
        }
      } catch (e) {
        if (!mounted) return;
        if (AppErrorMapper.isNetworkError(e) || appState.isOffline) {
          setState(() {
            _isRetryingStartup = false;
            _startupNetworkError = AppErrorMapper.friendlyMessage(e);
          });
          return;
        }
      }
      if (!mounted) return;
    }

    // If initial cold sync flagged network loss before onboarding/login with an active session
    if (appState.isOffline && activeUserId != null && appState.currentUser == null) {
      setState(() {
        _isRetryingStartup = false;
        _startupNetworkError = appState.syncError ?? AppErrorMapper.offlineMessage;
      });
      return;
    }

    final isEmailUnconfirmed =
        appState.authRepo.isConnected &&
        authUser != null &&
        authUser.emailConfirmedAt == null;

    final String targetRoute;

    if (appState.currentUserId == null || appState.currentUser == null) {
      if (!appState.hasSeenOnboarding) {
        targetRoute = '/onboarding';
      } else {
        targetRoute = '/login';
      }
    } else if (isEmailUnconfirmed) {
      appState.pendingVerificationEmail ??= authUser.email;
      targetRoute = '/confirm-email';
    } else if (appState.currentUser?.isAdmin == true) {
      targetRoute = '/admin';
    } else {
      if (appState.currentUser?.setupComplete == true) {
        targetRoute = '/home';
      } else {
        targetRoute = '/setup';
      }
    }

    _navigateOut(targetRoute);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_startupNetworkError != null) {
      final appState = AqentraScope.of(context);
      return AqentraNetworkLossScreen(
        isReconnecting: _isRetryingStartup || appState.isSyncing,
        message: _startupNetworkError,
        onRetry: _retryStartup,
        secondaryLabel: 'Go to Sign In',
        onSecondaryTap: () {
          appState.signOut();
          _navigateOut('/login');
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.blurple,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            FadeTransition(
              opacity: _logoFade,
              child: const AqentraLogo(
                iconSize: 56,
                fontSize: 38,
                color: Colors.white,
                showSubtitle: false,
              ),
            ),
            const SizedBox(height: 12),
            SlideTransition(
              position: _subtitleSlide,
              child: FadeTransition(
                opacity: _subtitleFade,
                child: Text(
                  'Campus Peer Tutoring',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            const Spacer(flex: 2),
            FadeTransition(
              opacity: _spinnerFade,
              child: const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
            const Spacer(flex: 1),
          ],
        ),
      ),
    );
  }
}

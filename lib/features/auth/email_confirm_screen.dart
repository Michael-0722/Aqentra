import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/app_error_mapper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../state/app_state.dart';

class EmailConfirmScreen extends StatefulWidget {
  final String? email;
  final void Function(String route)? onNavigate;

  const EmailConfirmScreen({
    super.key,
    this.email,
    this.onNavigate,
  });

  @override
  State<EmailConfirmScreen> createState() => _EmailConfirmScreenState();
}

class _EmailConfirmScreenState extends State<EmailConfirmScreen> {
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  Timer? _pollTimer;
  StreamSubscription<AuthState>? _authSub;
  bool _isChecking = false;
  bool _hasNavigated = false;
  bool _listenersInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_listenersInitialized) {
      _listenersInitialized = true;
      final appState = AqentraScope.of(context);
      if (appState.authRepo.isConnected) {
        _startAutoConfirmationWatch(appState);
      }
    }
  }

  void _startAutoConfirmationWatch(AppState appState) {
    _authSub = SupabaseService.client?.auth.onAuthStateChange.listen((data) {
      if (data.session?.user.emailConfirmedAt != null) {
        _runAutoCheck();
      }
    });

    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _runAutoCheck();
    });
  }

  Future<void> _runAutoCheck() async {
    if (!mounted || _isChecking || _hasNavigated) return;
    _isChecking = true;
    try {
      final appState = AqentraScope.of(context);
      final confirmed = await appState.checkEmailConfirmed();
      if (confirmed && mounted && !_hasNavigated) {
        _hasNavigated = true;
        _navigateNext(appState.currentUser?.setupComplete == true ? '/home' : '/setup');
      }
    } finally {
      _isChecking = false;
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _pollTimer?.cancel();
    _authSub?.cancel();
    super.dispose();
  }

  String _resolveDisplayEmail(AppState appState) {
    return widget.email ??
        appState.pendingVerificationEmail ??
        appState.currentUser?.email ??
        'student@umindanao.edu.ph';
  }

  void _startCooldown() {
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds > 1) {
        setState(() => _cooldownSeconds--);
      } else {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      }
    });
  }

  void _handleBackToRegister() {
    if (widget.onNavigate != null) {
      widget.onNavigate!('/register');
    } else if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed('/register');
    }
  }

  void _navigateNext(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  Future<void> _handleConfirmTap() async {
    final appState = AqentraScope.of(context);
    if (appState.authRepo.isConnected) {
      final confirmed = await appState.checkEmailConfirmed();
      if (!mounted) return;
      if (confirmed) {
        _hasNavigated = true;
        _navigateNext(appState.currentUser?.setupComplete == true ? '/home' : '/setup');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appState.isOffline
                ? (appState.errorMessage ?? AppErrorMapper.offlineMessage)
                : 'Email not confirmed yet. Please click the confirmation link in your UM inbox first.',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      _navigateNext('/setup');
    }
  }

  Future<void> _handleResendLink() async {
    if (_cooldownSeconds > 0) return;

    final appState = AqentraScope.of(context);
    final email = _resolveDisplayEmail(appState);

    final sent = await appState.resendVerificationCode(email);
    if (!mounted) return;

    if (sent) {
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Confirmation link resent to $email'),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.errorMessage ?? 'Unable to resend confirmation link.'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final cardSurface = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    final displayEmail = _resolveDisplayEmail(appState);

    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: Back arrow + Step 2 of 2
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    key: const Key('confirm_back_button'),
                    onTap: _handleBackToRegister,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: cardSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: primaryText,
                      ),
                    ),
                  ),
                  Text(
                    'Step 2 of 2',
                    style: AppTypography.bodySmall.copyWith(
                      color: mutedText,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Mail icon badge
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.blurple.withValues(alpha: 0.16)
                        : AppColors.blurpleLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.blurple.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_rounded,
                    size: 28,
                    color: AppColors.blurple,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Headline & Target Email Pill
              Text(
                'Check your UM inbox',
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'We sent a confirmation link to:',
                style: AppTypography.bodyMedium.copyWith(
                  color: mutedText,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.blurple.withValues(alpha: 0.15)
                        : AppColors.blurpleLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.blurple.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    displayEmail,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? Colors.white : AppColors.blurple,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 3-Step Guide Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How to finish verification',
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildStepRow(
                      number: '1',
                      color: AppColors.blurple,
                      text: 'Open your @umindanao.edu.ph inbox (check Spam if needed).',
                      textColor: mutedText,
                    ),
                    const SizedBox(height: 10),
                    _buildStepRow(
                      number: '2',
                      color: AppColors.blurple,
                      text: 'Click "Confirm your mail" in the email from Supabase.',
                      textColor: mutedText,
                    ),
                    const SizedBox(height: 10),
                    _buildStepRow(
                      number: '3',
                      color: AppColors.emerald,
                      text: 'This screen will update automatically once confirmed.',
                      textColor: mutedText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (appState.authRepo.isConnected)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.blurple,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Waiting for email confirmation…',
                      style: AppTypography.bodySmall.copyWith(
                        color: mutedText,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 24),

              // Primary Continue CTA
              AqentraButton(
                key: const Key('confirm_via_link_button'),
                label: "I've Confirmed My Email →",
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isLoading: appState.isLoading,
                onPressed: _handleConfirmTap,
              ),
              const SizedBox(height: 18),

              // Resend Footer
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    "Didn't receive the email? ",
                    style: AppTypography.bodySmall.copyWith(
                      color: mutedText,
                      fontSize: 13,
                    ),
                  ),
                  AqentraButton(
                    key: const Key('resend_code_button'),
                    label: _cooldownSeconds > 0
                        ? 'Resend link (${_cooldownSeconds}s)'
                        : 'Resend link',
                    variant: ButtonVariant.ghost,
                    onPressed: _cooldownSeconds > 0 ? null : _handleResendLink,
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow({
    required String number,
    required Color color,
    required String text,
    required Color textColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.copyWith(
              color: textColor,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

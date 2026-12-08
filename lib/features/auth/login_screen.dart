import 'package:flutter/material.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../state/app_state.dart';
import 'widgets/gmail_icon.dart';

class LoginScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const LoginScreen({super.key, this.onNavigate});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  String? _validateEmail(String email) {
    if (email.isEmpty) {
      return 'Please enter your email';
    }
    if (!AuthRepository.isValidEmailFormat(email)) {
      return 'Please enter a valid email address';
    }
    if (!AuthRepository.isUmindanaoEmail(email)) {
      return 'Please use your UM email (@umindanao.edu.ph)';
    }
    return null;
  }

  Future<void> _handleSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final emailValidation = _validateEmail(email);
    String? passwordValidation;
    if (password.isEmpty) {
      passwordValidation = 'Please enter your password';
    } else if (password.length < 8) {
      passwordValidation = 'Password must be at least 8 characters';
    }

    setState(() {
      _emailError = emailValidation;
      _passwordError = passwordValidation;
    });

    if (emailValidation != null || passwordValidation != null) return;

    final appState = AqentraScope.of(context);
    final success = await appState.signIn(email, password);

    if (!mounted) return;

    if (success) {
      if (appState.currentUser?.isAdmin == true) {
        _navigateTo('/admin');
      } else {
        final isSetupDone = appState.currentUser?.setupComplete ?? false;
        _navigateTo(isSetupDone ? '/home' : '/setup');
      }
    } else {
      final errMsg = appState.errorMessage ?? 'Sign in failed. Check credentials.';
      final isUnconfirmed = errMsg.toLowerCase().contains('email not confirmed');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errMsg,
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
          action: isUnconfirmed
              ? SnackBarAction(
                  label: 'Verify',
                  textColor: Colors.white,
                  onPressed: () => _navigateTo('/confirm-email'),
                )
              : null,
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final appState = AqentraScope.of(context);
    if (appState.isLoading) return;

    final success = await appState.signInWithGoogle();
    if (!mounted) return;

    if (success) {
      if (appState.currentUser?.isAdmin == true) {
        _navigateTo('/admin');
      } else {
        final isSetupDone = appState.currentUser?.setupComplete ?? false;
        _navigateTo(isSetupDone ? '/home' : '/setup');
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.errorMessage ?? 'Google sign in failed. Please try again.'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openForgotPasswordSheet() {
    final prefilled = _emailController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _ForgotPasswordSheet(
          initialEmail: prefilled,
          validateEmail: _validateEmail,
          onResetSent: (resetEmail) {
            messenger.showSnackBar(
              SnackBar(
                content: Text('Password reset link sent to $resetEmail'),
                backgroundColor: AppColors.blurple,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top-left Brand Lockup (no back button, no UM Campus pill)
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.blurple.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            size: 20,
                            color: AppColors.blurple,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Aqentra',
                        style: AppTypography.displayLarge.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.blurple,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Left-aligned editorial headline
                Text(
                  'Welcome back',
                  style: AppTypography.displayMedium.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to your account',
                  style: AppTypography.bodyMedium.copyWith(
                    color: mutedText,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 28),

                // Email Field
                AqentraTextField(
                  key: const Key('login_email_field'),
                  label: 'Email',
                  hint: 'name@umindanao.edu.ph',
                  controller: _emailController,
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: mutedText),
                  onChanged: (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                ),
                const SizedBox(height: 18),

                // Password Field
                AqentraTextField(
                  key: const Key('login_password_field'),
                  label: 'Password',
                  hint: 'Enter your password',
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  errorText: _passwordError,
                  prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: mutedText),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: mutedText,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Primary CTA
                AqentraButton(
                  label: 'Sign in →',
                  variant: ButtonVariant.primary,
                  isFullWidth: true,
                  isLoading: appState.isLoading,
                  onPressed: _handleSignIn,
                ),
                const SizedBox(height: 6),

                // Forgot Password directly underneath Sign in button
                Center(
                  child: TextButton(
                    key: const Key('forgot_password_button'),
                    onPressed: appState.isLoading ? null : _openForgotPasswordSheet,
                    child: Text(
                      'Forgot password?',
                      style: AppTypography.bodySmall.copyWith(
                        color: appState.isLoading ? mutedText : AppColors.blurple,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: borderColor, thickness: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'or',
                        style: AppTypography.bodySmall.copyWith(color: mutedText),
                      ),
                    ),
                    Expanded(child: Divider(color: borderColor, thickness: 1)),
                  ],
                ),
                const SizedBox(height: 20),

                // Google / Gmail Secondary Tactile Button with CustomPainter M Icon
                _GoogleSignInButton(
                  key: const Key('google_signin_button'),
                  isDisabled: appState.isLoading,
                  onPressed: _handleGoogleSignIn,
                ),
                const SizedBox(height: 28),

                // Footer
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'New to Aqentra? ',
                      style: AppTypography.bodyMedium.copyWith(color: mutedText),
                    ),
                    GestureDetector(
                      key: const Key('login_create_account_link'),
                      onTap: () {
                        if (widget.onNavigate != null) {
                          widget.onNavigate!('/register');
                        } else {
                          Navigator.of(context).pushNamed('/register');
                        }
                      },
                      child: Text(
                        'Create account',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.blurple,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleSignInButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool isDisabled;

  const _GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isDisabled = false,
  });

  @override
  State<_GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<_GoogleSignInButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = widget.isDisabled || widget.onPressed == null;
    const double bevelHeight = 4.0;
    final double currentOffset = (!disabled && _isPressed) ? bevelHeight : 0.0;
    final double currentBevel = (!disabled && !_isPressed) ? bevelHeight : 0.0;

    final bgColor = disabled
        ? (isDark ? AppColors.darkBorder.withValues(alpha: 0.5) : AppColors.slateExtraLight)
        : (isDark ? AppColors.darkCardBg : AppColors.cardBg);
    final bevelColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final textColor = disabled
        ? (isDark ? AppColors.darkTextMuted : AppColors.slate)
        : (isDark ? AppColors.darkText : AppColors.obsidian);

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _isPressed = true),
        onTapUp: disabled ? null : (_) => setState(() => _isPressed = false),
        onTapCancel: disabled ? null : () => setState(() => _isPressed = false),
        onTap: disabled ? null : widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          margin: EdgeInsets.only(
            top: currentOffset,
            bottom: bevelHeight - currentOffset,
          ),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.slateLight,
              width: 1.5,
            ),
            boxShadow: !disabled && currentBevel > 0
                ? [
                    BoxShadow(
                      color: bevelColor,
                      offset: Offset(0, currentBevel),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GmailIcon(size: 18),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Continue with Google',
                  style: AppTypography.buttonText.copyWith(
                    color: textColor,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordSheet extends StatefulWidget {
  final String initialEmail;
  final String? Function(String email) validateEmail;
  final void Function(String resetEmail) onResetSent;

  const _ForgotPasswordSheet({
    required this.initialEmail,
    required this.validateEmail,
    required this.onResetSent,
  });

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _resetEmailController;
  String? _emailError;
  String? _backendError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _resetEmailController = TextEditingController(
      text: widget.initialEmail.isNotEmpty ? widget.initialEmail : '',
    );
  }

  @override
  void dispose() {
    _resetEmailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    final resetEmail = _resetEmailController.text.trim();
    final validationError = widget.validateEmail(resetEmail);

    if (validationError != null) {
      setState(() {
        _emailError = validationError;
        _backendError = null;
      });
      return;
    }

    setState(() {
      _emailError = null;
      _backendError = null;
      _isSubmitting = true;
    });

    final appState = AqentraScope.of(context);
    final success = await appState.sendPasswordReset(resetEmail);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      widget.onResetSent(resetEmail);
    } else {
      setState(() {
        _isSubmitting = false;
        _backendError = appState.errorMessage ?? 'Unable to send reset link. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: borderColor, width: 1)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.blurple.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      size: 20,
                      color: AppColors.blurple,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Reset Password',
                      style: AppTypography.titleLarge.copyWith(
                        color: primaryText,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: mutedText, size: 20),
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your UM campus email and we will send you a password reset link.',
                style: AppTypography.bodySmall.copyWith(
                  color: mutedText,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              AqentraTextField(
                key: const Key('forgot_email_field'),
                label: 'Email',
                hint: 'name@umindanao.edu.ph',
                controller: _resetEmailController,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: mutedText),
                onChanged: (_) {
                  if (_emailError != null || _backendError != null) {
                    setState(() {
                      _emailError = null;
                      _backendError = null;
                    });
                  }
                },
              ),
              if (_backendError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _backendError!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              AqentraButton(
                key: const Key('send_reset_link_button'),
                label: 'Send Reset Link →',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isLoading: _isSubmitting,
                onPressed: _handleSendResetLink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

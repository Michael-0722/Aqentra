import 'package:flutter/material.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../state/app_state.dart';

class RegisterScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const RegisterScreen({super.key, this.onNavigate});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = true;

  String? _firstNameError;
  String? _lastNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _termsError;

  int _passwordScore = 0; // 0 = empty, 1 = weak, 2 = medium, 3 = strong

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordOrConfirmChanged);
    _confirmPasswordController.addListener(_onConfirmChanged);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordOrConfirmChanged);
    _confirmPasswordController.removeListener(_onConfirmChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onConfirmChanged() {
    setState(() {});
  }

  void _onPasswordOrConfirmChanged() {
    final pass = _passwordController.text;
    int nextScore = 0;
    if (pass.isNotEmpty) {
      final hasMinLength = pass.length >= 8;
      final hasNumber = RegExp(r'[0-9]').hasMatch(pass);
      final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pass);
      final isLong = pass.length >= 12;

      nextScore = 1;
      if (hasMinLength && hasNumber) {
        nextScore = 2;
        if (isLong && hasSpecial) {
          nextScore = 3;
        }
      }
    }

    setState(() {
      _passwordScore = nextScore;
    });
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  void _handleBackToLogin() {
    if (widget.onNavigate != null) {
      widget.onNavigate!('/login');
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  Future<void> _handleSignUp() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    String? firstErr;
    String? lastErr;
    String? emailErr;
    String? passErr;
    String? confirmErr;
    String? termsErr;

    if (firstName.isEmpty) {
      firstErr = 'Please enter your first name';
    } else if (firstName.length > 30) {
      firstErr = 'First name is too long';
    }

    if (lastName.isEmpty) {
      lastErr = 'Please enter your last name';
    } else if (lastName.length > 30) {
      lastErr = 'Last name is too long';
    }

    if (email.isEmpty) {
      emailErr = 'Please enter your email';
    } else if (!AuthRepository.isValidEmailFormat(email)) {
      emailErr = 'Please enter a valid email address';
    } else if (!AuthRepository.isUmindanaoEmail(email)) {
      emailErr = 'Please use your UM email (@umindanao.edu.ph)';
    }

    if (password.isEmpty) {
      passErr = 'Please enter a password';
    } else if (password.length < 8) {
      passErr = 'Password must be at least 8 characters';
    } else if (!RegExp(r'[0-9]').hasMatch(password)) {
      passErr = 'Password must include at least 1 number';
    }

    if (confirm.isEmpty) {
      confirmErr = 'Please confirm your password';
    } else if (confirm != password) {
      confirmErr = 'Passwords do not match';
    }

    if (!_acceptedTerms) {
      termsErr = 'Please agree to the UM Student Honor Code';
    }

    setState(() {
      _firstNameError = firstErr;
      _lastNameError = lastErr;
      _emailError = emailErr;
      _passwordError = passErr;
      _confirmPasswordError = confirmErr;
      _termsError = termsErr;
    });

    if (firstErr != null ||
        lastErr != null ||
        emailErr != null ||
        passErr != null ||
        confirmErr != null ||
        termsErr != null) {
      return;
    }

    final appState = AqentraScope.of(context);
    final success = await appState.signUp(
      firstName: firstName,
      lastName: lastName,
      email: email,
      password: password,
    );

    if (!mounted) return;

    if (success) {
      _navigateTo('/confirm-email');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.errorMessage ?? 'Registration failed. Try again.'),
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

    Color strengthColor = borderColor;
    String strengthLabel = '';

    switch (_passwordScore) {
      case 1:
        strengthColor = AppColors.coral;
        strengthLabel = 'Weak';
        break;
      case 2:
        strengthColor = AppColors.amber;
        strengthLabel = 'Medium';
        break;
      case 3:
        strengthColor = AppColors.emerald;
        strengthLabel = 'Strong';
        break;
    }

    final bool passwordsMatch = _confirmPasswordController.text.isNotEmpty &&
        _confirmPasswordController.text == _passwordController.text;

    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: Back arrow to /login + Step 1 of 2
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    key: const Key('register_back_button'),
                    onTap: _handleBackToLogin,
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
                    'Step 1 of 2',
                    style: AppTypography.bodySmall.copyWith(
                      color: mutedText,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Left-aligned editorial headline
              Text(
                'Join Campus',
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Create your UM peer tutoring account',
                style: AppTypography.bodyMedium.copyWith(
                  color: mutedText,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),

              // Atomic First & Last Name (1NF / 3NF)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AqentraTextField(
                      key: const Key('register_first_name_field'),
                      label: 'First Name',
                      hint: 'Alex',
                      controller: _firstNameController,
                      errorText: _firstNameError,
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 19, color: mutedText),
                      onChanged: (_) {
                        if (_firstNameError != null) setState(() => _firstNameError = null);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AqentraTextField(
                      key: const Key('register_last_name_field'),
                      label: 'Last Name',
                      hint: 'Rivera',
                      controller: _lastNameController,
                      errorText: _lastNameError,
                      onChanged: (_) {
                        if (_lastNameError != null) setState(() => _lastNameError = null);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Email (Label 'Email' only)
              AqentraTextField(
                key: const Key('register_email_field'),
                label: 'Email',
                hint: 'name@umindanao.edu.ph',
                controller: _emailController,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: mutedText),
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
              const SizedBox(height: 16),

              // Password
              AqentraTextField(
                key: const Key('register_password_field'),
                label: 'Password',
                hint: '8+ chars with a number',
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
                  if (_passwordError != null) setState(() => _passwordError = null);
                },
              ),
              const SizedBox(height: 8),

              // 3-Segment Password Strength Meter
              if (_passwordScore > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Password strength',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11,
                        color: mutedText,
                      ),
                    ),
                    Text(
                      strengthLabel,
                      key: const Key('passwordStrengthLabel'),
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: strengthColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: List.generate(3, (index) {
                    final bool isActive = index < _passwordScore;
                    final Color segColor = isActive ? strengthColor : borderColor;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index < 2 ? 6 : 0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            key: index == 0 ? const Key('passwordStrengthBar') : null,
                            height: 6,
                            color: segColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
              ] else
                const SizedBox(height: 8),

              // Confirm Password with live match badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Confirm Password',
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (passwordsMatch) ...[
                        const SizedBox(width: 8),
                        Text(
                          '✓ Matches',
                          key: const Key('confirm_password_match_badge'),
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  AqentraTextField(
                    key: const Key('register_confirm_password_field'),
                    hint: 'Re-enter your password',
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    errorText: _confirmPasswordError,
                    prefixIcon: Icon(Icons.lock_reset_rounded, size: 20, color: mutedText),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: mutedText,
                      ),
                      onPressed: () => setState(
                        () => _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                    onChanged: (_) {
                      if (_confirmPasswordError != null) {
                        setState(() => _confirmPasswordError = null);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // UM Honor Code Checkbox (checked by default)
              InkWell(
                key: const Key('honor_code_checkbox_row'),
                onTap: () {
                  setState(() {
                    _acceptedTerms = !_acceptedTerms;
                    if (_acceptedTerms) _termsError = null;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          key: const Key('honor_code_checkbox'),
                          value: _acceptedTerms,
                          activeColor: AppColors.blurple,
                          checkColor: Colors.white,
                          side: BorderSide(color: borderColor, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (val) {
                            setState(() {
                              _acceptedTerms = val ?? false;
                              if (_acceptedTerms) _termsError = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 12,
                              color: mutedText,
                              height: 1.4,
                            ),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'UM Student Honor Code',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 12,
                                  color: AppColors.blurple,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(text: ' & peer tutoring guidelines.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_termsError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _termsError!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.coral,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 22),

              // Create Account Button
              AqentraButton(
                label: 'Create Account →',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isLoading: appState.isLoading,
                onPressed: _handleSignUp,
              ),
              const SizedBox(height: 18),

              // Footer link to /login
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: AppTypography.bodyMedium.copyWith(color: mutedText),
                  ),
                  GestureDetector(
                    key: const Key('register_sign_in_link'),
                    onTap: _handleBackToLogin,
                    child: Text(
                      'Sign in →',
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
    );
  }
}

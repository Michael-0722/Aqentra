import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/constants/academic_catalog.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../state/app_state.dart';

class AcademicSetupScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const AcademicSetupScreen({super.key, this.onNavigate});

  @override
  State<AcademicSetupScreen> createState() => _AcademicSetupScreenState();
}

class _AcademicSetupScreenState extends State<AcademicSetupScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0; // 0, 1, 2

  String? _selectedLevel;
  final List<String> _selectedSubjects = [];
  final _schoolNameController = TextEditingController();
  String? _selectedAvatarUrl;
  String? _stepError;

  @override
  void dispose() {
    _pageController.dispose();
    _schoolNameController.dispose();
    super.dispose();
  }

  void _nextStep() {
    setState(() => _stepError = null);

    if (_currentStep == 0) {
      if (_selectedLevel == null) {
        setState(() => _stepError = 'Please select your academic level');
        return;
      }
    } else if (_currentStep == 1) {
      if (_selectedSubjects.isEmpty) {
        setState(() => _stepError = 'Please select at least 1 subject');
        return;
      }
    }

    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishSetup();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
        _stepError = null;
      });
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (result.isNotEmpty) {
        final file = result.first;
        final bytes = await file.xFile.readAsBytes();
        if (!mounted) return;
        if (bytes.isEmpty) {
          setState(() => _stepError = 'Selected photo is empty or unreadable.');
          return;
        }
        if (bytes.length > AppConstants.maxImageBytes) {
          setState(() => _stepError = 'Profile photo must be 5 MB or smaller.');
          return;
        }
        final ext = (file.extension ?? 'png').toLowerCase();
        final mime = ext == 'jpg' || ext == 'jpeg' ? 'jpeg' : ext;
        final dataUri = 'data:image/$mime;base64,${base64Encode(bytes)}';
        setState(() {
          _selectedAvatarUrl = dataUri;
          _stepError = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _stepError = 'Unable to pick profile photo. Please try again.');
    }
  }

  void _finishSetup() {
    final appState = AqentraScope.of(context);
    appState.completeSetup(
      academicLevel: _selectedLevel ?? '1st Year',
      subjects: _selectedSubjects,
      schoolName: _schoolNameController.text.trim().isNotEmpty
          ? _schoolNameController.text.trim()
          : 'Campus Network',
      avatarUrl: _selectedAvatarUrl,
    );

    if (widget.onNavigate != null) {
      widget.onNavigate!('/feed');
    } else {
      Navigator.of(context).pushReplacementNamed('/feed');
    }
  }

  void _toggleSubject(String subject) {
    setState(() {
      _stepError = null;
      if (_selectedSubjects.contains(subject)) {
        _selectedSubjects.remove(subject);
      } else {
        if (_selectedSubjects.length < 5) {
          _selectedSubjects.add(subject);
        } else {
          _stepError = 'You can select up to 5 subjects';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double progress = (_currentStep + 1) / 3.0;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.obsidian),
                onPressed: _prevStep,
              )
            : null,
        title: Text(
          'Step ${_currentStep + 1} of 3',
          style: AppTypography.titleMedium.copyWith(fontSize: 14, color: AppColors.slate),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 6,
                  color: AppColors.slateLight,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    key: const Key('setupProgressBar'),
                    widthFactor: progress,
                    child: Container(
                      color: AppColors.blurple,
                    ),
                  ),
                ),
              ),
            ),

            // Step Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1AcademicLevel(),
                  _buildStep2Subjects(),
                  _buildStep3Campus(),
                ],
              ),
            ),

            // Error Display if any
            if (_stepError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                child: Text(
                  _stepError!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

            // Bottom Next / Complete Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: AqentraButton(
                label: _currentStep == 2 ? 'Complete Setup →' : 'Next →',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                onPressed: _nextStep,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1AcademicLevel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Text(
            'What level are you?',
            style: AppTypography.displayMedium.copyWith(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'We personalize peer tutors, study questions, and materials to match your current level.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 28),
          Expanded(
            child: ListView.separated(
              itemCount: AcademicCatalog.academicLevels.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final level = AcademicCatalog.academicLevels[index];
                final isSelected = _selectedLevel == level;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedLevel = level;
                    _stepError = null;
                  }),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.blurpleLight : AppColors.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppColors.blurple : AppColors.slateLight,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          level,
                          style: AppTypography.titleMedium.copyWith(
                            color: isSelected ? AppColors.blurple : AppColors.obsidian,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        if (isSelected)
                          const Icon(Icons.check_circle_rounded, color: AppColors.blurple, size: 22)
                        else
                          const Icon(Icons.radio_button_off_rounded, color: AppColors.slate, size: 22),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Subjects() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            'Choose your subjects',
            style: AppTypography.displayMedium.copyWith(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick 1 to 5 subjects or courses to personalize your feed and tutors.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SearchableSubjectPicker(
              selectedSubjects: _selectedSubjects,
              maxSelections: 5,
              scrollableCatalog: true,
              searchHint: 'Search subjects or add custom (e.g. Calculus 2, CE 212)...',
              onToggleSubject: _toggleSubject,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Campus() {
    final appState = AqentraScope.of(context);
    final userName = appState.currentUser?.displayName ?? 'Student';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Text(
              'Your campus identity',
              style: AppTypography.displayMedium.copyWith(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your university or college to connect with classmates taking the same courses.',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: 32),

            // Avatar Picker
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    key: const Key('setup_avatar_picker'),
                    onTap: _pickProfilePhoto,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        AqentraAvatar(
                          name: userName,
                          imageUrl: _selectedAvatarUrl,
                          radius: 46,
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.blurple,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        key: const Key('setup_upload_photo_button'),
                        onPressed: _pickProfilePhoto,
                        icon: const Icon(Icons.photo_library_outlined, size: 16),
                        label: Text(
                          _selectedAvatarUrl == null ? 'Upload Photo (Optional)' : 'Change Photo',
                        ),
                      ),
                      if (_selectedAvatarUrl != null)
                        TextButton(
                          key: const Key('setup_remove_photo_button'),
                          onPressed: () => setState(() => _selectedAvatarUrl = null),
                          child: Text(
                            'Remove',
                            style: TextStyle(color: AppColors.coral),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // School Name Field
            AqentraTextField(
              label: 'School or College Name (Optional)',
              hint: 'e.g. UM • College of Computing Education',
              controller: _schoolNameController,
              prefixIcon: const Icon(Icons.apartment_rounded, size: 20, color: AppColors.slate),
            ),
            const SizedBox(height: 20),

            // Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.slateLight, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, color: AppColors.emerald, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Ready to join the community',
                        style: AppTypography.titleMedium.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Level: ${_selectedLevel ?? "None"} • ${_selectedSubjects.length} subjects chosen',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

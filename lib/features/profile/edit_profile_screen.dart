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

class EditProfileScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  final VoidCallback? onSaveSuccess;

  const EditProfileScreen({
    super.key,
    this.onNavigate,
    this.onSaveSuccess,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _schoolController;
  late TextEditingController _bioController;
  String _selectedLevel = '1st Year';
  List<String> _selectedSubjects = [];
  String? _selectedAvatarUrl;
  String? _errorMessage;
  bool _initialized = false;

  final List<String> _avatarPresets = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=256&q=80',
    'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=256&q=80',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=256&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=256&q=80',
  ];

  void _clearErrorOnEdit() {
    if (_errorMessage != null && mounted) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController()..addListener(_clearErrorOnEdit);
    _lastNameController = TextEditingController()..addListener(_clearErrorOnEdit);
    _schoolController = TextEditingController()..addListener(_clearErrorOnEdit);
    _bioController = TextEditingController()..addListener(_clearErrorOnEdit);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final user = AqentraScope.of(context).currentUser;
      if (user != null) {
        _firstNameController.text = user.resolvedFirstName;
        _lastNameController.text = user.resolvedLastName;
        _schoolController.text = user.schoolName ?? '';
        _bioController.text = user.bio ?? '';
        _selectedLevel = user.academicLevel ?? '1st Year';
        _selectedSubjects = List<String>.from(user.subjects);
        _selectedAvatarUrl = user.avatarUrl;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _schoolController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _popOrNavigate() {
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else if (widget.onNavigate != null) {
      widget.onNavigate!('/me');
    }
  }

  void _handleSave() {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final bio = _bioController.text.trim();

    if (firstName.isEmpty || lastName.isEmpty) {
      setState(() => _errorMessage = 'Please enter both your first name and last name.');
      return;
    }

    if (firstName.length > AppConstants.maxNameLength ||
        lastName.length > AppConstants.maxNameLength) {
      setState(
        () => _errorMessage =
            'First and last name cannot exceed ${AppConstants.maxNameLength} characters each.',
      );
      return;
    }

    if (_schoolController.text.trim().length > 80) {
      setState(() => _errorMessage = 'School / department name cannot exceed 80 characters.');
      return;
    }

    if (bio.length > AppConstants.maxBioLength) {
      setState(() => _errorMessage = 'Bio cannot exceed ${AppConstants.maxBioLength} characters.');
      return;
    }

    final appState = AqentraScope.of(context);
    appState.updateProfile(
      firstName: firstName,
      lastName: lastName,
      schoolName: _schoolController.text.trim(),
      bio: bio,
      subjects: _selectedSubjects,
      academicLevel: _selectedLevel,
      avatarUrl: _selectedAvatarUrl,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully.', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.emeraldDark,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (widget.onSaveSuccess != null) {
      widget.onSaveSuccess!();
    }
    _popOrNavigate();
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
          setState(() => _errorMessage = 'Selected photo is empty or unreadable.');
          return;
        }
        if (bytes.length > AppConstants.maxImageBytes) {
          setState(() => _errorMessage = 'Profile photo must be 5 MB or smaller.');
          return;
        }
        final ext = (file.extension ?? 'png').toLowerCase();
        final mime = ext == 'jpg' || ext == 'jpeg' ? 'jpeg' : ext;
        final dataUri = 'data:image/$mime;base64,${base64Encode(bytes)}';
        setState(() {
          _selectedAvatarUrl = dataUri;
          _errorMessage = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Unable to pick profile photo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        leading: IconButton(
          key: const Key('edit_profile_cancel_icon_button'),
          icon: const Icon(Icons.close_rounded, color: AppColors.obsidian),
          onPressed: _popOrNavigate,
        ),
        title: Text(
          'Edit Profile',
          style: AppTypography.titleLarge.copyWith(fontSize: 18),
        ),
        actions: [
          TextButton(
            key: const Key('edit_profile_cancel_text_button'),
            onPressed: _popOrNavigate,
            child: Text(
              'Cancel',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar Selector
            Center(
              child: Column(
                children: [
                  AqentraAvatar(
                    name: [
                      _firstNameController.text.trim(),
                      _lastNameController.text.trim(),
                    ].where((s) => s.isNotEmpty).join(' ').isNotEmpty
                        ? [
                            _firstNameController.text.trim(),
                            _lastNameController.text.trim(),
                          ].where((s) => s.isNotEmpty).join(' ')
                        : 'You',
                    imageUrl: _selectedAvatarUrl,
                    radius: 44,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('edit_upload_photo_btn'),
                    onPressed: _pickProfilePhoto,
                    icon: const Icon(Icons.photo_camera_outlined, size: 17),
                    label: const Text('Upload Photo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.blurple,
                      side: BorderSide(color: AppColors.blurple.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Or choose an avatar preset',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: _avatarPresets.map((url) {
                      final isSel = _selectedAvatarUrl == url;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedAvatarUrl = url),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSel ? AppColors.blurple : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: AqentraAvatar(
                            name: 'Preset',
                            imageUrl: url,
                            radius: 18,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Atomic First & Last Name
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AqentraTextField(
                    key: const Key('edit_first_name_field'),
                    label: 'First Name *',
                    hint: 'First name',
                    controller: _firstNameController,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AqentraTextField(
                    key: const Key('edit_last_name_field'),
                    label: 'Last Name *',
                    hint: 'Last name',
                    controller: _lastNameController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // School / Campus
            AqentraTextField(
              key: const Key('edit_school_field'),
              label: 'School / Campus',
              hint: 'e.g. UC Berkeley, MIT, Stanford',
              controller: _schoolController,
            ),
            const SizedBox(height: 16),

            // Academic Level
            Text(
              'Academic Level',
              style: AppTypography.titleMedium.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AcademicCatalog.academicLevels.map((lvl) {
                final isSel = _selectedLevel == lvl;
                return ChoiceChip(
                  key: Key('edit_level_chip_$lvl'),
                  label: Text(lvl),
                  selected: isSel,
                  selectedColor: AppColors.blurple,
                  backgroundColor: AppColors.cardBg,
                  labelStyle: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 12,
                    fontWeight: isSel ? FontWeight.w600 : FontWeight.normal,
                    color: isSel ? Colors.white : AppColors.obsidian,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSel ? AppColors.blurple : AppColors.slateLight,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedLevel = lvl);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Subjects multi-select with search & custom subject support
            Text(
              'Subjects (Select or add any course)',
              style: AppTypography.titleMedium.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 8),
            SearchableSubjectPicker(
              selectedSubjects: _selectedSubjects,
              extraCustomSubjects: _selectedSubjects,
              chipKeyBuilder: (subj) => Key('edit_subject_chip_$subj'),
              onToggleSubject: (subj) {
                setState(() {
                  if (_selectedSubjects.contains(subj)) {
                    _selectedSubjects.remove(subj);
                  } else {
                    _selectedSubjects.add(subj);
                  }
                });
              },
            ),
            const SizedBox(height: 20),

            // Bio (max 200 chars)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bio',
                  style: AppTypography.titleMedium.copyWith(fontSize: 14),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _bioController,
                  builder: (context, val, _) {
                    final len = val.text.length;
                    return Text(
                      '$len / 200',
                      key: const Key('edit_bio_counter'),
                      style: AppTypography.bodySmall.copyWith(
                        color: len > 200 ? AppColors.coral : AppColors.slate,
                        fontWeight: len > 200 ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            AqentraTextField(
              key: const Key('edit_bio_field'),
              hint: 'Introduce your academic focus, passions, and study goals...',
              controller: _bioController,
              maxLines: 4,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.coral,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 30),

            // Actions: Save & Cancel
            AqentraButton(
              key: const Key('edit_profile_save_button'),
              label: 'Save Profile Changes',
              variant: ButtonVariant.primary,
              isFullWidth: true,
              isTactile: true,
              onPressed: _handleSave,
            ),
            const SizedBox(height: 12),
            AqentraButton(
              key: const Key('edit_profile_cancel_button'),
              label: 'Discard Changes',
              variant: ButtonVariant.secondary,
              isFullWidth: true,
              isTactile: false,
              onPressed: _popOrNavigate,
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../core/widgets/subject_pill.dart';
import '../../state/app_state.dart';

class VerifyTutorScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const VerifyTutorScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<VerifyTutorScreen> createState() => _VerifyTutorScreenState();
}

class _VerifyTutorScreenState extends State<VerifyTutorScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isSubmitted = false;

  final List<String> _selectedSubjects = [];
  final TextEditingController _experienceController = TextEditingController();
  String _proofUrl = '';
  String _proofFileName = '';
  String? _stepError;

  @override
  void dispose() {
    _pageController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _nextPage() {
    setState(() => _stepError = null);

    if (_currentPage == 0) {
      if (_selectedSubjects.isEmpty) {
        setState(() => _stepError = 'Please select at least one subject to teach.');
        return;
      }
    } else if (_currentPage == 1) {
      final expLen = _experienceController.text.trim().length;
      if (expLen < AppConstants.minExperienceLength) {
        setState(
          () => _stepError =
              'Please describe your tutoring experience (at least ${AppConstants.minExperienceLength} characters).',
        );
        return;
      }
      if (expLen > AppConstants.maxExperienceLength) {
        setState(
          () => _stepError =
              'Experience summary cannot exceed ${AppConstants.maxExperienceLength} characters.',
        );
        return;
      }
    }

    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentPage++);
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentPage--;
        _stepError = null;
      });
    } else {
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      } else {
        _navigateTo('/me');
      }
    }
  }

  Future<void> _pickProofDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );
      if (result.isEmpty) return;
      final file = result.first;
      final bytes = await file.xFile.readAsBytes();
      if (bytes.isEmpty) {
        if (!mounted) return;
        setState(() => _stepError = 'Selected document is empty or unreadable.');
        return;
      }
      if (bytes.length > 10 * 1024 * 1024) {
        if (!mounted) return;
        setState(() => _stepError = 'Document must be 10MB or smaller.');
        return;
      }
      final ext = (file.extension ?? 'pdf').toLowerCase();
      final mime = ext == 'pdf'
          ? 'application/pdf'
          : (ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : 'image/$ext');
      final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';
      if (!mounted) return;
      setState(() {
        _proofUrl = dataUri;
        _proofFileName = file.name;
        _stepError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _stepError = 'Unable to open file picker. Please try again.');
    }
  }

  void _submitApplication() {
    final appState = AqentraScope.of(context);
    appState.submitTutorApplication(
      subjects: _selectedSubjects,
      experience: _experienceController.text.trim(),
      proofUrl: _proofUrl.isNotEmpty ? _proofUrl : null,
    );

    setState(() {
      _isSubmitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isSubmitted) {
      return _buildConfirmationView();
    }

    final double progress = (_currentPage + 1) / 4.0;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.obsidian),
          onPressed: _prevPage,
        ),
        title: Text(
          'Become a Campus Tutor',
          style: AppTypography.titleLarge.copyWith(fontSize: 18),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.slateLight,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.blurple),
            minHeight: 4,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1Subjects(),
                  _buildStep2Experience(),
                  _buildStep3Proof(),
                  _buildStep4Review(),
                ],
              ),
            ),
            if (_stepError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  _stepError!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.coral,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.cardBg,
              child: Row(
                children: [
                  if (_currentPage > 0) ...[
                    Expanded(
                      flex: 1,
                      child: AqentraButton(
                        label: 'Back',
                        variant: ButtonVariant.secondary,
                        isTactile: false,
                        onPressed: _prevPage,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: AqentraButton(
                      key: Key(_currentPage == 3 ? 'verify_submit_button' : 'verify_next_button'),
                      label: _currentPage == 3 ? 'Submit Application 🚀' : 'Continue →',
                      variant: ButtonVariant.primary,
                      isTactile: true,
                      onPressed: _currentPage == 3 ? _submitApplication : _nextPage,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Step 1: Subjects
  Widget _buildStep1Subjects() {
    return SingleChildScrollView(
      key: const Key('step_1_subjects_view'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step 1 of 4', style: AppTypography.bodySmall.copyWith(color: AppColors.blurple, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('What subjects do you want to teach?', style: AppTypography.displayMedium.copyWith(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            'Select the subject areas where you have coursework mastery, high grades, or peer teaching experience.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 16),
          SearchableSubjectPicker(
            selectedSubjects: _selectedSubjects,
            extraCustomSubjects: _selectedSubjects,
            chipKeyBuilder: (subj) => Key('subject_chip_$subj'),
            onToggleSubject: (subj) {
              setState(() {
                _stepError = null;
                if (_selectedSubjects.contains(subj)) {
                  _selectedSubjects.remove(subj);
                } else {
                  _selectedSubjects.add(subj);
                }
              });
            },
          ),
        ],
      ),
    );
  }

  // Step 2: Experience
  Widget _buildStep2Experience() {
    return SingleChildScrollView(
      key: const Key('step_2_experience_view'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step 2 of 4', style: AppTypography.bodySmall.copyWith(color: AppColors.blurple, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Your Qualifications & Experience', style: AppTypography.displayMedium.copyWith(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            'Describe relevant college courses, tutoring background, grades, or projects that demonstrate your ability to help campus peers.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Experience Summary *', style: AppTypography.titleMedium.copyWith(fontSize: 14)),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _experienceController,
                builder: (context, val, _) {
                  final len = val.text.trim().length;
                  final isMet = len >= 50;
                  return Text(
                    '$len / 50 min chars',
                    key: const Key('experience_counter_text'),
                    style: AppTypography.bodySmall.copyWith(
                      color: isMet ? AppColors.emerald : AppColors.coral,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          AqentraTextField(
            key: const Key('experience_text_field'),
            hint: 'e.g., Completed Data Structures (CS61B) with an A. Served as a teaching assistant for 2 semesters, helping over 80 undergraduates with algorithm analysis and dynamic programming...',
            controller: _experienceController,
            maxLines: 6,
          ),
        ],
      ),
    );
  }

  // Step 3: Proof
  Widget _buildStep3Proof() {
    return SingleChildScrollView(
      key: const Key('step_3_proof_view'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step 3 of 4', style: AppTypography.bodySmall.copyWith(color: AppColors.blurple, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Proof of Qualification', style: AppTypography.displayMedium.copyWith(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            'Upload an unofficial transcript, student ID, or recommendation letter (optional, but speeds up verification).',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.blurple.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  _proofUrl.isNotEmpty ? Icons.check_circle_rounded : Icons.cloud_upload_outlined,
                  size: 48,
                  color: _proofUrl.isNotEmpty ? AppColors.emerald : AppColors.blurple,
                ),
                const SizedBox(height: 12),
                Text(
                  _proofUrl.isNotEmpty ? 'Document Attached!' : 'Upload Unofficial Transcript or ID',
                  style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _proofUrl.isNotEmpty
                      ? (_proofFileName.isNotEmpty ? _proofFileName : 'Document ready for review')
                      : 'PDF, PNG, or JPG up to 10MB',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                AqentraButton(
                  key: const Key('upload_document_button'),
                  label: _proofUrl.isNotEmpty ? 'Replace Document' : 'Select Document',
                  icon: Icons.upload_file_rounded,
                  variant: ButtonVariant.secondary,
                  isTactile: false,
                  onPressed: _pickProofDocument,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Step 4: Review
  Widget _buildStep4Review() {
    return SingleChildScrollView(
      key: const Key('step_4_review_view'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step 4 of 4', style: AppTypography.bodySmall.copyWith(color: AppColors.blurple, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Review Your Application', style: AppTypography.displayMedium.copyWith(fontSize: 22)),
          const SizedBox(height: 8),
          Text('Double check your submission details before sending to campus moderators.', style: AppTypography.bodyMedium.copyWith(color: AppColors.slate)),
          const SizedBox(height: 20),

          // Subjects Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.slateLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Subjects to Teach', style: AppTypography.titleMedium.copyWith(fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _selectedSubjects.map((s) => SubjectPill(subject: s, showPrefixHash: true)).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Experience Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.slateLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Experience & Qualifications', style: AppTypography.titleMedium.copyWith(fontSize: 14)),
                const SizedBox(height: 6),
                Text(
                  _experienceController.text.trim(),
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Proof Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.slateLight),
            ),
            child: Row(
              children: [
                const Icon(Icons.attachment_rounded, color: AppColors.blurple),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _proofUrl.isNotEmpty ? 'Document attached' : 'No document attached (optional)',
                    style: AppTypography.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Post-submit Confirmation View
  Widget _buildConfirmationView() {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppColors.emeraldLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.emerald.withValues(alpha: 0.3), width: 3),
                ),
                child: const Center(
                  child: Icon(Icons.school_rounded, color: AppColors.emerald, size: 48),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Application Submitted! 🎉',
                textAlign: TextAlign.center,
                style: AppTypography.displayMedium.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 12),
              Text(
                'Our campus moderators review tutor applications within 24 hours. You will receive a notification once verified.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.slate, height: 1.4),
              ),
              const SizedBox(height: 36),
              AqentraButton(
                key: const Key('confirmation_feed_button'),
                label: 'Return to Feed',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isTactile: true,
                onPressed: () => _navigateTo('/feed'),
              ),
              const SizedBox(height: 12),
              AqentraButton(
                key: const Key('confirmation_profile_button'),
                label: 'View My Profile',
                variant: ButtonVariant.secondary,
                isFullWidth: true,
                isTactile: false,
                onPressed: () => _navigateTo('/me'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

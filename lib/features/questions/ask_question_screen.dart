import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/constants/academic_catalog.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/xp_reward_overlay.dart';
import '../../state/app_state.dart';

class AskQuestionScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const AskQuestionScreen({super.key, this.onNavigate});

  @override
  State<AskQuestionScreen> createState() => _AskQuestionScreenState();
}

class _AskQuestionScreenState extends State<AskQuestionScreen> {
  String? _selectedSubject;
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  bool _isAnonymous = false;
  final List<String> _attachments = [];
  final List<String> _attachmentNames = [];

  String? _subjectError;
  String? _titleError;
  String? _bodyError;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(() => setState(() {}));
    _bodyController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    setState(() {
      _subjectError = null;
      _titleError = null;
      _bodyError = null;
    });

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    bool isValid = true;

    if (_selectedSubject == null) {
      _subjectError = 'Please select a subject';
      isValid = false;
    }

    if (title.isEmpty) {
      _titleError = 'Please enter a question title';
      isValid = false;
    } else if (title.length < AppConstants.minTitleLength) {
      _titleError = 'Title must be at least ${AppConstants.minTitleLength} characters';
      isValid = false;
    } else if (title.length > AppConstants.maxTitleLength) {
      _titleError = 'Title cannot exceed ${AppConstants.maxTitleLength} characters';
      isValid = false;
    }

    if (body.isEmpty) {
      _bodyError = 'Please describe your question in detail';
      isValid = false;
    } else if (body.length < AppConstants.minBodyLength) {
      _bodyError = 'Body must be at least ${AppConstants.minBodyLength} characters';
      isValid = false;
    } else if (body.length > AppConstants.maxBodyLength) {
      _bodyError = 'Body cannot exceed ${AppConstants.maxBodyLength} characters';
      isValid = false;
    }

    setState(() {});

    if (!isValid) return;

    final appState = AqentraScope.of(context);
    appState.addQuestion(
      subject: _selectedSubject!,
      title: title,
      body: body,
      imageUrls: _attachments,
      isAnonymous: _isAnonymous,
    );

    XpRewardOverlay.show(
      context,
      xp: 15,
      message: 'Question Posted!',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🎉 Question posted! Classmates have been notified.'),
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (widget.onNavigate != null) {
      widget.onNavigate!('/feed');
    } else if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed('/feed');
    }
  }

  Future<void> _addAttachment() async {
    if (_attachments.length >= AppConstants.maxAttachments) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 3 image attachments allowed.'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (result.isEmpty || !mounted) return;

      final remaining = AppConstants.maxAttachments - _attachments.length;
      final selected = result.take(remaining);
      final newUrls = <String>[];
      final newNames = <String>[];

      for (final file in selected) {
        final bytes = await file.xFile.readAsBytes();
        if (bytes.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('File "${file.name}" is empty or unreadable.'),
                backgroundColor: AppColors.coral,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          continue;
        }
        if (bytes.length > AppConstants.maxImageBytes) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Image "${file.name}" exceeds the 5 MB size limit.'),
                backgroundColor: AppColors.coral,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          continue;
        }
        final ext = (file.extension ?? 'png').toLowerCase();
        final mime = ext == 'jpg' || ext == 'jpeg' ? 'jpeg' : ext;
        newUrls.add('data:image/$mime;base64,${base64Encode(bytes)}');
        newNames.add(file.name);
      }

      if (!mounted || newUrls.isEmpty) return;
      setState(() {
        _attachments.addAll(newUrls);
        _attachmentNames.addAll(newNames);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to pick image from storage.'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
      if (index < _attachmentNames.length) {
        _attachmentNames.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(
          'Ask a Question',
          style: AppTypography.titleLarge.copyWith(fontSize: 18),
        ),
        centerTitle: false,
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.obsidian),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            } else if (widget.onNavigate != null) {
              widget.onNavigate!('/feed');
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subject Selector Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Subject *',
                    style: AppTypography.titleMedium.copyWith(fontSize: 14),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedSubject != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(
                            _selectedSubject!,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.blurple,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      GestureDetector(
                        key: const Key('ask_subject_browse_btn'),
                        onTap: () async {
                          final picked = await SubjectPickerSheet.show(
                            context,
                            title: 'Select Subject',
                            subtitle: 'Search UM courses or add your own custom subject',
                            selectedSubject: _selectedSubject,
                            extraCustomSubjects: [
                              ...?appState.currentUser?.subjects,
                              ?_selectedSubject,
                            ],
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _selectedSubject = picked;
                              _subjectError = null;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.blurpleLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.search_rounded, size: 13, color: AppColors.blurple),
                              SizedBox(width: 4),
                              Text(
                                'Search / + Custom',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.blurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (_selectedSubject != null &&
                          !AcademicCatalog.isPresetSubject(_selectedSubject!))
                        _selectedSubject!,
                      ...AcademicCatalog.mergeWithCustomSubjects(
                        appState.currentUser?.subjects ?? const [],
                      ),
                    ].map((subj) {
                      final isSel = _selectedSubject == subj;
                      final emoji = AcademicCatalog.subjectIcons[subj];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SubjectPill(
                          subject: subj,
                          isSelected: isSel,
                          showPrefixHash: true,
                          emoji: emoji,
                          onTap: () => setState(() {
                            _selectedSubject = subj;
                            _subjectError = null;
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              if (_subjectError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _subjectError!,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.coral, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 20),

              // Title Field
              AqentraTextField(
                label: 'Question Title *',
                hint: 'e.g. How do I optimize Dijkstra with PriorityQueue in Dart?',
                controller: _titleController,
                errorText: _titleError,
                maxLines: 2,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${_titleController.text.length}/${AppConstants.maxTitleLength}',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11,
                      color: _titleController.text.length > AppConstants.maxTitleLength ? AppColors.coral : AppColors.slate,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Body Field
              AqentraTextField(
                label: 'Details & Context *',
                hint: 'Explain what you tried, paste snippets or formulas, and describe where you are stuck...',
                controller: _bodyController,
                errorText: _bodyError,
                maxLines: 6,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${_bodyController.text.length}/${AppConstants.maxBodyLength}',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11,
                      color: _bodyController.text.length > AppConstants.maxBodyLength ? AppColors.coral : AppColors.slate,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Attachment previews & add button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Attachments (${_attachments.length}/${AppConstants.maxAttachments})',
                    style: AppTypography.titleMedium.copyWith(fontSize: 14),
                  ),
                  TextButton.icon(
                    onPressed: _attachments.length < AppConstants.maxAttachments ? _addAttachment : null,
                    icon: const Icon(Icons.attach_file_rounded, size: 18, color: AppColors.blurple),
                    label: Text(
                      'Attach Image',
                      style: AppTypography.buttonText.copyWith(color: AppColors.blurple, fontSize: 13),
                    ),
                  ),
                ],
              ),
              if (_attachments.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _attachments.asMap().entries.map((entry) {
                    final index = entry.key;
                    final filename = index < _attachmentNames.length
                        ? _attachmentNames[index]
                        : 'image_${index + 1}.png';
                    return Chip(
                      label: Text(filename, style: const TextStyle(fontSize: 12)),
                      avatar: const Icon(Icons.image_outlined, size: 16, color: AppColors.slate),
                      deleteIcon: const Icon(Icons.close_rounded, size: 16),
                      onDeleted: () => _removeAttachment(index),
                      backgroundColor: AppColors.cardBg,
                      side: const BorderSide(color: AppColors.slateLight),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),

              // Anonymous Toggle Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.slateLight, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _isAnonymous ? AppColors.slateLight : AppColors.blurpleLight,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isAnonymous ? Icons.masks_rounded : Icons.person_rounded,
                        size: 20,
                        color: _isAnonymous ? AppColors.slate : AppColors.blurple,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAnonymous ? 'Posting Anonymously' : 'Posting as ${user?.displayName ?? "You"}',
                            key: const Key('postingAsLabel'),
                            style: AppTypography.titleMedium.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isAnonymous
                                ? 'Your name and avatar are hidden from peers'
                                : 'Build campus reputation & earn 15 XP',
                            style: AppTypography.bodySmall.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isAnonymous,
                      activeThumbColor: AppColors.blurple,
                      onChanged: (val) => setState(() => _isAnonymous = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Post Button
              AqentraButton(
                label: 'Post Question (+15 XP) →',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isLoading: appState.isLoading,
                onPressed: appState.isLoading ? null : _handleSubmit,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

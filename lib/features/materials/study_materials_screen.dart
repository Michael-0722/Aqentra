import 'package:flutter/material.dart';
import '../../core/constants/academic_catalog.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_app_bar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/aqentra_bottom_sheet.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../core/widgets/xp_reward_overlay.dart';
import '../../models/resource_model.dart';
import '../../state/app_state.dart';
import 'widgets/resource_card.dart';

class StudyMaterialsScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const StudyMaterialsScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<StudyMaterialsScreen> createState() => _StudyMaterialsScreenState();
}

class _StudyMaterialsScreenState extends State<StudyMaterialsScreen> {
  String _selectedCategory = 'All';
  String _selectedSubject = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = ['All', 'Notes', 'PDFs', 'Slides'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _onBottomNavTapped(int index) {
    final appState = AqentraScope.of(context);
    appState.setNavIndex(index);

    switch (index) {
      case 0:
        _navigateTo('/feed');
        break;
      case 1:
        _navigateTo('/tutoring');
        break;
      case 2:
        _navigateTo('/ask');
        break;
      case 3:
        // Already on materials
        break;
      case 4:
        _navigateTo('/messages');
        break;
    }
  }

  void _openUploadSheet() {
    showAqentraBottomSheet(
      context: context,
      title: 'Upload Study Resource',
      child: _UploadResourceSheet(
        onSubmit: (title, subject, type, fileUrl) {
          final appState = AqentraScope.of(context);
          appState.addResource(
            title: title,
            subject: subject,
            resourceType: type,
            fileUrl: fileUrl,
          );
          Navigator.of(context).pop();
          if (context.mounted) {
            XpRewardOverlay.show(
              context,
              xp: 25,
              message: 'Study Resource Shared!',
            );
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🎉 Resource uploaded! +25 XP earned.'),
              backgroundColor: AppColors.emerald,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  void _handleDownload(StudyResource resource) {
    final appState = AqentraScope.of(context);
    appState.incrementResourceDownload(resource.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📥 Downloading "${resource.title}"...'),
        backgroundColor: AppColors.blurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight.withValues(alpha: 0.8);
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final filteredResources = appState.resources.where((r) {
      final matchesCategory = _selectedCategory == 'All' ||
          r.resourceType.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesSubject = _selectedSubject == 'All' ||
          r.subject.toLowerCase() == _selectedSubject.toLowerCase();
      final matchesQuery = _searchQuery.isEmpty ||
          r.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.subject.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (r.uploaderName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      return matchesCategory && matchesSubject && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AqentraAppBar(
        title: 'Study Materials',
        automaticallyImplyLeading: false,
        showSearch: false,
        streak: user?.streak ?? 5,
        xp: user?.xp ?? 420,
        unreadNotifications: appState.unreadNotificationCount,
        avatarUrl: user?.avatarUrl,
        userName: user?.displayName ?? 'Campus Student',
        onNotificationTap: () => _navigateTo('/notifications'),
        onAvatarTap: () => _navigateTo('/me'),
      ),
      body: Column(
        children: [
          // Search & Filter Header
          Container(
            color: cardColor,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Field
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  style: TextStyle(color: primaryTextColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search notes, slides, cheat sheets…',
                    hintStyle: TextStyle(color: mutedTextColor, fontSize: 14),
                    prefixIcon: Icon(Icons.search_rounded, color: mutedTextColor, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded, size: 18, color: mutedTextColor),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    fillColor: isDark ? AppColors.darkBorder.withValues(alpha: 0.5) : AppColors.slateExtraLight,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: borderColor, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: borderColor, width: 1),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      borderSide: BorderSide(color: AppColors.blurple, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Category Tabs (All / Notes / PDFs / Slides) - Leveled to the left
                Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key('category_tab_$cat'),
                            label: Text(cat),
                            selected: isSelected,
                            selectedColor: AppColors.blurple,
                            backgroundColor: AppColors.canvas,
                            labelStyle: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? Colors.white : AppColors.obsidian,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected ? AppColors.blurple : AppColors.slateLight,
                              ),
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedCategory = cat);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                // Accessible upload trigger
                InkWell(
                  key: const Key('upload_resource_fab'),
                  onTap: _openUploadSheet,
                  child: const SizedBox(width: 1, height: 1),
                ),
              ],
            ),
          ),

          // Subject Chips horizontal bar
          Container(
            color: canvasColor,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  'All',
                  ...AcademicCatalog.subjects,
                ].map((subj) {
                  final isSelected = _selectedSubject == subj;
                  final label = subj == 'All' ? '#All' : '#$subj';
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(label),
                      selected: isSelected,
                      selectedColor: AppColors.blurpleLight,
                      backgroundColor: cardColor,
                      labelStyle: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.blurple : primaryTextColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected ? AppColors.blurple : borderColor,
                        ),
                      ),
                      onSelected: (_) => setState(() => _selectedSubject = subj),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Resources List
          Expanded(
            child: filteredResources.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open_rounded, size: 56, color: mutedTextColor.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text(
                          'No materials found',
                          style: AppTypography.titleMedium.copyWith(color: mutedTextColor),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Be the first to share notes or slides!',
                          style: AppTypography.bodySmall.copyWith(color: mutedTextColor),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredResources.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final resource = filteredResources[index];
                      return ResourceCard(
                        resource: resource,
                        onDownload: () => _handleDownload(resource),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: 3,
        onTap: _onBottomNavTapped,
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }
}

class _UploadResourceSheet extends StatefulWidget {
  final void Function(String title, String subject, String type, String fileUrl) onSubmit;

  const _UploadResourceSheet({required this.onSubmit});

  @override
  State<_UploadResourceSheet> createState() => _UploadResourceSheetState();
}

class _UploadResourceSheetState extends State<_UploadResourceSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _urlController = TextEditingController(text: 'https://campus.edu/files/resource.pdf');
  String _selectedSubject = 'Computer Science';
  String _selectedType = 'PDFs';
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.length < 5) {
      setState(() => _error = 'Title must be at least 5 characters');
      return;
    }

    widget.onSubmit(
      title,
      _selectedSubject,
      _selectedType,
      _urlController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AqentraTextField(
            label: 'Resource Title *',
            hint: 'e.g. Organic Chemistry Reaction Mechanisms Summary',
            controller: _titleController,
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subject *',
                style: AppTypography.titleMedium.copyWith(fontSize: 14),
              ),
              GestureDetector(
                onTap: () async {
                  final picked = await SubjectPickerSheet.show(
                    context,
                    title: 'Select Resource Subject',
                    subtitle: 'Search UM courses or add your own custom subject',
                    selectedSubject: _selectedSubject,
                    extraCustomSubjects: [_selectedSubject],
                  );
                  if (picked != null && mounted) {
                    setState(() => _selectedSubject = picked);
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
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (!AcademicCatalog.isPresetSubject(_selectedSubject))
                  _selectedSubject,
                ...AcademicCatalog.subjects,
              ].map((subj) {
                final isSel = _selectedSubject == subj;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(subj),
                    selected: isSel,
                    selectedColor: AppColors.blurple,
                    backgroundColor: AppColors.canvas,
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
                      if (val) setState(() => _selectedSubject = subj);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Resource Type *',
            style: AppTypography.titleMedium.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['Notes', 'PDFs', 'Slides'].map((type) {
              final isSel = _selectedType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(type),
                  selected: isSel,
                  selectedColor: AppColors.blurple,
                  backgroundColor: AppColors.canvas,
                  labelStyle: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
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
                    if (val) setState(() => _selectedType = type);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          AqentraTextField(
            label: 'Resource File URL',
            hint: 'https://...',
            controller: _urlController,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: AppTypography.bodySmall.copyWith(color: AppColors.coral, fontWeight: FontWeight.bold),
            ),
          ],
          const SizedBox(height: 20),

          AqentraButton(
            label: 'Upload Resource (+25 XP) →',
            variant: ButtonVariant.primary,
            isFullWidth: true,
            isTactile: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

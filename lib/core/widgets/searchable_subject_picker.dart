import 'package:flutter/material.dart';
import '../constants/academic_catalog.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Reusable searchable UM college-grouped subject picker that lets users
/// filter presets or add any custom subject/course code inline.
class SearchableSubjectPicker extends StatefulWidget {
  final List<String> selectedSubjects;
  final ValueChanged<String> onToggleSubject;
  final List<String> extraCustomSubjects;
  final bool singleSelect;
  final int? maxSelections;
  final bool showPrefixHash;
  final bool showSelectedSummary;
  final bool showCollegeFilter;
  final bool scrollableCatalog;
  final bool allowCustomAdd;
  final String searchHint;
  final Key Function(String subject)? chipKeyBuilder;

  const SearchableSubjectPicker({
    super.key,
    required this.selectedSubjects,
    required this.onToggleSubject,
    this.extraCustomSubjects = const [],
    this.singleSelect = false,
    this.maxSelections,
    this.showPrefixHash = false,
    this.showSelectedSummary = true,
    this.showCollegeFilter = true,
    this.scrollableCatalog = false,
    this.allowCustomAdd = true,
    this.searchHint = 'Search or type custom (e.g. Calculus 2, CE 212)...',
    this.chipKeyBuilder,
  });

  @override
  State<SearchableSubjectPicker> createState() =>
      _SearchableSubjectPickerState();
}

class _SearchableSubjectPickerState extends State<SearchableSubjectPicker> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _sessionCustomSubjects = [];
  String _query = '';
  String? _selectedCollege;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _allCustomSubjects {
    return AcademicCatalog.extractCustomSubjects([
      ..._sessionCustomSubjects,
      ...widget.extraCustomSubjects,
      ...widget.selectedSubjects,
    ]);
  }

  bool _hasExactMatch(String rawQuery) {
    final normalized = rawQuery.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return AcademicCatalog.isPresetSubject(normalized) ||
        _allCustomSubjects.any((s) => s.toLowerCase() == normalized);
  }

  void _addCustomFromQuery() {
    final trimmed = _searchController.text.trim();
    if (trimmed.length < 2 || trimmed.length > 48) return;

    // If it matches an existing preset/custom case-insensitively, toggle that exact label.
    final normalized = trimmed.toLowerCase();
    final existingPreset = AcademicCatalog.subjects.where(
      (s) => s.toLowerCase() == normalized,
    );
    if (existingPreset.isNotEmpty) {
      final match = existingPreset.first;
      if (!widget.selectedSubjects.contains(match)) {
        widget.onToggleSubject(match);
      }
      _clearSearch();
      return;
    }

    final existingCustom = _allCustomSubjects.where(
      (s) => s.toLowerCase() == normalized,
    );
    final subjectToUse =
        existingCustom.isNotEmpty ? existingCustom.first : trimmed;

    if (!_sessionCustomSubjects.any((s) => s.toLowerCase() == normalized)) {
      _sessionCustomSubjects.insert(0, subjectToUse);
    }

    if (!widget.selectedSubjects.contains(subjectToUse)) {
      widget.onToggleSubject(subjectToUse);
    }
    _clearSearch();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final innerColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final trimmedQuery = _query.trim();
    final queryLower = trimmedQuery.toLowerCase();
    final canAddCustom = widget.allowCustomAdd &&
        trimmedQuery.length >= 2 &&
        trimmedQuery.length <= 48 &&
        !_hasExactMatch(trimmedQuery);

    final customSubjects = _allCustomSubjects
        .where((s) => queryLower.isEmpty || s.toLowerCase().contains(queryLower))
        .toList();

    final matchingColleges = <_CollegeGroup>[];
    for (final entry in AcademicCatalog.collegeCategories.entries) {
      if (_selectedCollege != null &&
          queryLower.isEmpty &&
          entry.key != _selectedCollege) {
        continue;
      }
      final collegeLower = entry.key.toLowerCase();
      final filteredItems = entry.value.where((subj) {
        if (queryLower.isEmpty) return true;
        return subj.toLowerCase().contains(queryLower) ||
            collegeLower.contains(queryLower);
      }).toList();
      if (filteredItems.isNotEmpty) {
        matchingColleges.add(_CollegeGroup(entry.key, filteredItems));
      }
    }

    final catalogContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (customSubjects.isNotEmpty)
          _buildGroupCard(
            title: 'Custom Subjects',
            badgeLabel: '${customSubjects.length}',
            subjects: customSubjects,
            isCustomGroup: true,
            cardColor: cardColor,
            innerColor: innerColor,
            borderColor: borderColor,
            primaryText: primaryText,
            isDark: isDark,
          ),
        for (final group in matchingColleges)
          _buildGroupCard(
            title: group.title,
            subjects: group.subjects,
            isCustomGroup: false,
            cardColor: cardColor,
            innerColor: innerColor,
            borderColor: borderColor,
            primaryText: primaryText,
            isDark: isDark,
          ),
        if (customSubjects.isEmpty && matchingColleges.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Icon(Icons.menu_book_rounded, size: 32, color: mutedText),
                const SizedBox(height: 8),
                Text(
                  trimmedQuery.length >= 2
                      ? 'No preset match — tap "+ Add" above to include "$trimmedQuery".'
                      : 'Keep typing to search or add a custom subject.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(color: mutedText),
                ),
              ],
            ),
          ),
      ],
    );

    final topControls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search Input
        TextField(
          key: const Key('subject_picker_search_field'),
          controller: _searchController,
          onChanged: (val) => setState(() => _query = val),
          onSubmitted: (_) {
            if (canAddCustom) _addCustomFromQuery();
          },
          style: TextStyle(color: primaryText, fontSize: 13.5),
          decoration: InputDecoration(
            hintText: widget.searchHint,
            hintStyle: TextStyle(color: mutedText, fontSize: 13),
            prefixIcon: Icon(Icons.search_rounded, color: mutedText, size: 19),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    key: const Key('subject_picker_clear_search'),
                    icon: Icon(Icons.close_rounded, size: 18, color: mutedText),
                    onPressed: _clearSearch,
                  )
                : null,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            filled: true,
            fillColor: cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: AppColors.blurple, width: 1.8),
            ),
          ),
        ),

        // Dynamic "+ Add Custom Subject" Banner
        if (canAddCustom) ...[
          const SizedBox(height: 8),
          InkWell(
            key: const Key('add_custom_subject_button'),
            borderRadius: BorderRadius.circular(14),
            onTap: _addCustomFromQuery,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.blurple.withValues(alpha: 0.18)
                    : AppColors.blurpleLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.blurple.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    size: 18,
                    color: AppColors.blurple,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '+ Add "$trimmedQuery" as custom subject',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? Colors.white : AppColors.blurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blurple,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Selected Chips Summary
        if (widget.showSelectedSummary &&
            widget.selectedSubjects.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'SELECTED',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: mutedText,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.blurple.withValues(alpha: 0.2)
                      : AppColors.blurpleLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.maxSelections != null
                      ? '${widget.selectedSubjects.length}/${widget.maxSelections}'
                      : '${widget.selectedSubjects.length} selected',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.blurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: widget.selectedSubjects.map((subj) {
              return GestureDetector(
                onTap: () => widget.onToggleSubject(subj),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blurple,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.showPrefixHash ? '#$subj' : subj,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.close_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],

        // Compact College Filter Bar (hidden while typing search query)
        if (widget.showCollegeFilter && queryLower.isEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'FILTER BY COLLEGE',
            style: AppTypography.bodySmall.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildCollegePill(
                  label: 'All Colleges',
                  isSelected: _selectedCollege == null,
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  primaryText: primaryText,
                  onTap: () => setState(() => _selectedCollege = null),
                ),
                ...AcademicCatalog.colleges.map((college) {
                  final shortLabel =
                      AcademicCatalog.collegeShortNames[college] ?? college;
                  return _buildCollegePill(
                    label: shortLabel,
                    isSelected: _selectedCollege == college,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    onTap: () => setState(() {
                      _selectedCollege =
                          _selectedCollege == college ? null : college;
                    }),
                  );
                }),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
      ],
    );

    if (widget.scrollableCatalog) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          topControls,
          Expanded(
            child: SingleChildScrollView(child: catalogContent),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        topControls,
        catalogContent,
      ],
    );
  }

  Widget _buildCollegePill({
    required String label,
    required bool isSelected,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                    ? AppColors.blurple.withValues(alpha: 0.25)
                    : AppColors.blurpleLight)
                : cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.blurple : borderColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.blurple : primaryText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required String title,
    String? badgeLabel,
    required List<String> subjects,
    required bool isCustomGroup,
    required Color cardColor,
    required Color innerColor,
    required Color borderColor,
    required Color primaryText,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCustomGroup
              ? AppColors.blurple.withValues(alpha: 0.45)
              : borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isCustomGroup) ...[
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: AppColors.blurple,
                ),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                  ),
                ),
              ),
              if (badgeLabel != null)
                Text(
                  badgeLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blurple,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: subjects.map((subj) {
              final isSelected = widget.selectedSubjects.contains(subj);
              final label = widget.showPrefixHash ? '#$subj' : subj;
              return GestureDetector(
                key: widget.chipKeyBuilder?.call(subj),
                onTap: () => widget.onToggleSubject(subj),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.blurple : innerColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? AppColors.blurple : borderColor,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : primaryText,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _CollegeGroup {
  final String title;
  final List<String> subjects;

  const _CollegeGroup(this.title, this.subjects);
}

/// Bottom sheet helper allowing users to pick a single subject filter (or 'All')
/// or add/type a custom subject from Feed, Find Tutors, Ask Question, etc.
class SubjectPickerSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? selectedSubject;
  final List<String> extraCustomSubjects;
  final bool includeAllOption;
  final bool allowCustomAdd;

  const SubjectPickerSheet({
    super.key,
    required this.title,
    required this.subtitle,
    this.selectedSubject,
    this.extraCustomSubjects = const [],
    this.includeAllOption = false,
    this.allowCustomAdd = true,
  });

  static Future<String?> show(
    BuildContext context, {
    String title = 'Select Subject',
    String subtitle = 'Search UM courses or add your own custom subject',
    String? selectedSubject,
    List<String> extraCustomSubjects = const [],
    bool includeAllOption = false,
    bool allowCustomAdd = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkCanvas : AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.84,
        child: SubjectPickerSheet(
          title: title,
          subtitle: subtitle,
          selectedSubject: selectedSubject,
          extraCustomSubjects: extraCustomSubjects,
          includeAllOption: includeAllOption,
          allowCustomAdd: allowCustomAdd,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: mutedText.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.titleLarge.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (includeAllOption)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop('All'),
                    child: const Text(
                      'All Subjects',
                      style: TextStyle(
                        color: AppColors.blurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SearchableSubjectPicker(
                selectedSubjects: selectedSubject != null &&
                        selectedSubject != 'All'
                    ? [selectedSubject!]
                    : const [],
                extraCustomSubjects: extraCustomSubjects,
                singleSelect: true,
                showSelectedSummary: false,
                scrollableCatalog: true,
                allowCustomAdd: allowCustomAdd,
                searchHint: allowCustomAdd
                    ? 'Search or type custom (e.g. Calculus 2, CE 212)...'
                    : 'Search subjects or colleges...',
                onToggleSubject: (subj) => Navigator.of(context).pop(subj),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

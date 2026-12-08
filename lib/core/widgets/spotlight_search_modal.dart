import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../../models/question_model.dart';
import '../../models/person_model.dart';
import '../../models/resource_model.dart';
import '../../state/app_state.dart';

enum SpotlightCategory { action, question, tutor, resource }

class SpotlightItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final SpotlightCategory category;
  final VoidCallback onSelect;

  const SpotlightItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.category,
    required this.onSelect,
  });
}

class SpotlightSearchModal extends StatefulWidget {
  const SpotlightSearchModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => const SpotlightSearchModal(),
    );
  }

  @override
  State<SpotlightSearchModal> createState() => _SpotlightSearchModalState();
}

class _SpotlightSearchModalState extends State<SpotlightSearchModal> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _query = '';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {
        _query = _controller.text.trim().toLowerCase();
        _selectedIndex = 0;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<SpotlightItem> _buildResults(AppState appState) {
    final List<SpotlightItem> results = [];

    // 1. Actions
    final actions = [
      SpotlightItem(
        title: 'Ask a Question',
        subtitle: 'Post a new academic question to the community (+15 XP)',
        icon: Icons.add_circle_outline_rounded,
        iconColor: AppColors.blurple,
        category: SpotlightCategory.action,
        onSelect: () {
          Navigator.of(context).pop();
          Navigator.of(context).pushNamed('/ask');
        },
      ),
      SpotlightItem(
        title: appState.isDarkMode ? 'Switch to Light Mode' : 'Switch to Obsidian Dark Mode',
        subtitle: 'Toggle interface campus theme',
        icon: appState.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        iconColor: AppColors.amber,
        category: SpotlightCategory.action,
        onSelect: () {
          appState.toggleDarkMode();
          Navigator.of(context).pop();
        },
      ),
      SpotlightItem(
        title: 'Find a Verified Tutor',
        subtitle: 'Browse tutors and request 1-on-1 peer sessions',
        icon: Icons.school_rounded,
        iconColor: AppColors.emerald,
        category: SpotlightCategory.action,
        onSelect: () {
          Navigator.of(context).pop();
          appState.setNavIndex(1);
          Navigator.of(context).pushReplacementNamed('/tutoring');
        },
      ),
      SpotlightItem(
        title: 'Tutoring Chats & Study Files',
        subtitle: 'Open active sessions and shared notes, PDFs, and slides',
        icon: Icons.chat_bubble_rounded,
        iconColor: AppColors.coral,
        category: SpotlightCategory.action,
        onSelect: () {
          Navigator.of(context).pop();
          appState.setNavIndex(2);
          Navigator.of(context).pushReplacementNamed('/messages');
        },
      ),
    ];

    for (final act in actions) {
      if (_query.isEmpty ||
          act.title.toLowerCase().contains(_query) ||
          act.subtitle.toLowerCase().contains(_query)) {
        results.add(act);
      }
    }

    // 2. Questions
    for (final Question q in appState.questions) {
      if (_query.isNotEmpty &&
          (q.title.toLowerCase().contains(_query) ||
              q.body.toLowerCase().contains(_query) ||
              q.subject.toLowerCase().contains(_query))) {
        results.add(
          SpotlightItem(
            title: q.title,
            subtitle: '${q.subject} • ${q.authorName} • ${q.answerCount} answers',
            icon: Icons.help_outline_rounded,
            iconColor: AppColors.blurple,
            category: SpotlightCategory.question,
            onSelect: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/question/${q.id}', arguments: q.id);
            },
          ),
        );
      }
    }

    // 3. Tutors
    for (final Person t in appState.tutors) {
      if (_query.isNotEmpty &&
          (t.displayName.toLowerCase().contains(_query) ||
              (t.schoolName?.toLowerCase().contains(_query) ?? false) ||
              t.subjects.any((s) => s.toLowerCase().contains(_query)))) {
        results.add(
          SpotlightItem(
            title: t.displayName,
            subtitle: 'Tutor • ${t.schoolName ?? "Verified"} • ${t.subjects.join(", ")}',
            icon: Icons.person_rounded,
            iconColor: AppColors.emerald,
            category: SpotlightCategory.tutor,
            onSelect: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/profile/${t.id}', arguments: t.id);
            },
          ),
        );
      }
    }

    // 4. Study Materials
    for (final StudyResource r in appState.resources) {
      if (_query.isNotEmpty &&
          (r.title.toLowerCase().contains(_query) ||
              r.subject.toLowerCase().contains(_query) ||
              r.resourceType.toLowerCase().contains(_query))) {
        results.add(
          SpotlightItem(
            title: r.title,
            subtitle: '${r.subject} • ${r.resourceType.toUpperCase()} • ${r.downloadCount} downloads',
            icon: Icons.description_rounded,
            iconColor: AppColors.coral,
            category: SpotlightCategory.resource,
            onSelect: () {
              Navigator.of(context).pop();
              appState.setNavIndex(2);
              Navigator.of(context).pushReplacementNamed('/messages');
            },
          ),
        );
      }
    }

    return results;
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final results = _buildResults(appState);

    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final textColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            setState(() {
              if (results.isNotEmpty) {
                _selectedIndex = (_selectedIndex + 1) % results.length;
              }
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            setState(() {
              if (results.isNotEmpty) {
                _selectedIndex = (_selectedIndex - 1 + results.length) % results.length;
              }
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.enter) {
            if (results.isNotEmpty && _selectedIndex < results.length) {
              results[_selectedIndex].onSelect();
            }
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580, maxHeight: 520),
          child: Material(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            elevation: 16,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor, width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Search Input Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: AppColors.blurple, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            autofocus: true,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search questions, tutors, notes, actions...',
                              hintStyle: TextStyle(
                                fontSize: 15,
                                color: textMuted,
                                fontWeight: FontWeight.normal,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF334155) : AppColors.slateLight.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'ESC',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: borderColor),

                  // Results List
                  Flexible(
                    child: results.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.search_off_rounded, size: 40, color: textMuted),
                                const SizedBox(height: 8),
                                Text(
                                  'No campus matches found for "$_query"',
                                  style: TextStyle(color: textMuted, fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: results.length,
                            itemBuilder: (ctx, index) {
                              final item = results[index];
                              final isSelected = index == _selectedIndex;

                              return InkWell(
                                onTap: item.onSelect,
                                onHover: (hovered) {
                                  if (hovered) {
                                    setState(() => _selectedIndex = index);
                                  }
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? (isDark
                                            ? AppColors.blurple.withValues(alpha: 0.25)
                                            : AppColors.blurpleLight)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: isSelected
                                        ? Border.all(
                                            color: AppColors.blurple.withValues(alpha: 0.4),
                                            width: 1,
                                          )
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: item.iconColor.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(item.icon, color: item.iconColor, size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: textColor,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.subtitle,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: textMuted,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.subdirectory_arrow_left_rounded,
                                          size: 16,
                                          color: AppColors.blurple,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Footer shortcut hints
                  Divider(height: 1, color: borderColor),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Text(
                          'Navigate',
                          style: TextStyle(fontSize: 11, color: textMuted),
                        ),
                        const SizedBox(width: 4),
                        _buildKbdTag('↑↓', isDark, textMuted),
                        const SizedBox(width: 12),
                        Text(
                          'Open',
                          style: TextStyle(fontSize: 11, color: textMuted),
                        ),
                        const SizedBox(width: 4),
                        _buildKbdTag('↵', isDark, textMuted),
                        const Spacer(),
                        Text(
                          'Aqentra Spotlight',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.blurple,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKbdTag(String text, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF334155) : AppColors.slateLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }
}

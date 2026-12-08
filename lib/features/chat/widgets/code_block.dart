import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class CodeBlock extends StatelessWidget {
  final String code;
  final String? language;

  const CodeBlock({
    super.key,
    required this.code,
    this.language,
  });

  static const List<String> _keywords = [
    'final', 'const', 'var', 'class', 'void', 'return', 'if', 'else',
    'while', 'for', 'in', 'is', 'as', 'import', 'def', 'async', 'await',
    'new', 'this', 'super', 'true', 'false', 'null', 'try', 'catch', 'throw'
  ];

  static const List<String> _types = [
    'String', 'int', 'double', 'num', 'bool', 'List', 'Map', 'Set',
    'Node', 'PriorityQueue', 'DateTime', 'Future', 'Widget', 'BuildContext',
    'State', 'Key', 'Color', 'EdgeInsets', 'BorderRadius'
  ];

  List<TextSpan> _tokenizeLine(String line) {
    final spans = <TextSpan>[];

    // Check for comment
    final commentIdx = line.indexOf('//');
    String codePart = line;
    String? commentPart;

    if (commentIdx != -1) {
      codePart = line.substring(0, commentIdx);
      commentPart = line.substring(commentIdx);
    } else {
      final hashIdx = line.indexOf('#');
      if (hashIdx != -1) {
        codePart = line.substring(0, hashIdx);
        commentPart = line.substring(hashIdx);
      }
    }

    // Tokenize codePart using regex matching words, strings, and operators
    final tokenRegex = RegExp(r"('[^']*'|\x22[^\x22]*\x22|\b\d+(\.\d+)?\b|\b[a-zA-Z_]\w*\b|[^\s\w]+|\s+)");
    final matches = tokenRegex.allMatches(codePart);

    for (final m in matches) {
      final token = m.group(0)!;

      if (token.startsWith("'") || token.startsWith('"')) {
        // String literal
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFF34D399)), // Emerald green
        ));
      } else if (RegExp(r'^\d+(\.\d+)?$').hasMatch(token)) {
        // Number literal
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFFB923C)), // Orange
        ));
      } else if (_keywords.contains(token)) {
        // Language keyword
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFF472B6), fontWeight: FontWeight.bold), // Pink
        ));
      } else if (_types.contains(token)) {
        // Class/Type
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.w600), // Amber
        ));
      } else if (RegExp(r'^[a-zA-Z_]\w*$').hasMatch(token) &&
          codePart.indexOf(token, m.start) + token.length < codePart.length &&
          codePart[codePart.indexOf(token, m.start) + token.length] == '(') {
        // Function / Method invocation
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFF60A5FA), fontWeight: FontWeight.w600), // Sky Blue
        ));
      } else {
        // Standard identifier or symbols
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFE2E8F0)), // Crisp slate
        ));
      }
    }

    if (commentPart != null) {
      spans.add(TextSpan(
        text: commentPart,
        style: const TextStyle(
          color: Color(0xFF94A3B8), // Dimmed slate
          fontStyle: FontStyle.italic,
        ),
      ));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    // Strip markdown triple backtick fences if present
    String cleaned = code.trim();
    String detectedLang = language ?? '';

    if (cleaned.startsWith('```')) {
      final firstLineEnd = cleaned.indexOf('\n');
      if (firstLineEnd != -1) {
        if (detectedLang.isEmpty) {
          detectedLang = cleaned.substring(3, firstLineEnd).trim();
        }
        cleaned = cleaned.substring(firstLineEnd + 1);
      }
      if (cleaned.endsWith('```')) {
        cleaned = cleaned.substring(0, cleaned.length - 3).trim();
      }
    }

    // Build highlighted lines
    final lines = cleaned.split('\n');
    final allSpans = <TextSpan>[];

    for (int i = 0; i < lines.length; i++) {
      allSpans.addAll(_tokenizeLine(lines[i]));
      if (i < lines.length - 1) {
        allSpans.add(const TextSpan(text: '\n'));
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117), // GitHub / Discord dark terminal bg
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.blurple.withValues(alpha: 0.25), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (detectedLang.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(10),
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.emerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    detectedLang.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(14),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 13,
                  height: 1.45,
                ),
                children: allSpans,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AqentraAvatar extends StatelessWidget {
  static final Map<String, Uint8List> _decodedCache = {};

  final String? imageUrl;
  final String name;
  final double radius;
  final bool showOnlineDot;
  final bool isOnline;
  final String? equippedCosmetic;

  const AqentraAvatar({
    super.key,
    this.imageUrl,
    required this.name,
    this.radius = 20,
    this.showOnlineDot = false,
    this.isOnline = false,
    this.equippedCosmetic,
  });

  String _getInitials(String name) {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Color _getBackgroundColor(String name) {
    final colors = [
      AppColors.blurple,
      AppColors.emerald,
      AppColors.coral,
      AppColors.amber,
      const Color(0xFF8B5CF6),
      const Color(0xFFEC4899),
      const Color(0xFF06B6D4),
    ];
    final hash = name.codeUnits.fold(0, (prev, elem) => prev + elem);
    return colors[hash % colors.length];
  }

  Widget _buildImage(double diameter, String initials, Color bgColor) {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return _buildFallback(diameter, initials, bgColor);
    }

    if (url.startsWith('data:image/')) {
      final commaIdx = url.indexOf(',');
      if (commaIdx != -1) {
        try {
          var bytes = _decodedCache[url];
          if (bytes == null) {
            bytes = base64Decode(url.substring(commaIdx + 1));
            if (_decodedCache.length >= 40) {
              _decodedCache.remove(_decodedCache.keys.first);
            }
            _decodedCache[url] = bytes;
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Image.memory(
              bytes,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _buildFallback(diameter, initials, bgColor),
            ),
          );
        } catch (_) {}
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url,
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFallback(diameter, initials, bgColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double diameter = radius * 2;
    final initials = _getInitials(name);
    final bgColor = _getBackgroundColor(name);
    final hasGoldFrame = equippedCosmetic == 'item_deans_list_frame';
    final hasGradCap = equippedCosmetic == 'item_archie_grad_cap';
    final hasCyberAura = equippedCosmetic == 'item_cyber_aura';
    final hasEmeraldLaurel = equippedCosmetic == 'item_emerald_laurel';

    Widget avatarContent = _buildImage(diameter, initials, bgColor);

    if (hasGoldFrame) {
      avatarContent = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFD97706)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.amber.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
        child: avatarContent,
      );
    } else if (hasCyberAura) {
      avatarContent = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [AppColors.blurple, Color(0xFF06B6D4), Color(0xFF8B5CF6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.blurple.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
        child: avatarContent,
      );
    } else if (hasEmeraldLaurel) {
      avatarContent = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF34D399), AppColors.emerald, Color(0xFF059669)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.emerald.withValues(alpha: 0.4),
              blurRadius: 7,
            ),
          ],
        ),
        child: avatarContent,
      );
    }

    final showTopBadge =
        (hasGradCap || (hasGoldFrame && radius >= 16) || (hasEmeraldLaurel && radius >= 16));

    if (!showOnlineDot && !showTopBadge) {
      return avatarContent;
    }

    final double dotSize = (radius * 0.55).clamp(8.0, 14.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dotBorderColor = isDark ? AppColors.darkCardBg : Colors.white;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatarContent,
        if (hasGradCap)
          Positioned(
            right: -2,
            top: -3,
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: AppColors.blurple,
                shape: BoxShape.circle,
                border: Border.all(color: dotBorderColor, width: 1.5),
              ),
              child: Icon(
                Icons.school_rounded,
                size: (radius * 0.52).clamp(9.0, 15.0),
                color: Colors.white,
              ),
            ),
          )
        else if (hasGoldFrame && radius >= 16)
          Positioned(
            right: -2,
            top: -3,
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: AppColors.amberDark,
                shape: BoxShape.circle,
                border: Border.all(color: dotBorderColor, width: 1.5),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: (radius * 0.48).clamp(9.0, 14.0),
                color: Colors.white,
              ),
            ),
          )
        else if (hasEmeraldLaurel && radius >= 16)
          Positioned(
            right: -2,
            top: -3,
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: AppColors.emeraldDark,
                shape: BoxShape.circle,
                border: Border.all(color: dotBorderColor, width: 1.5),
              ),
              child: Icon(
                Icons.eco_rounded,
                size: (radius * 0.48).clamp(9.0, 14.0),
                color: Colors.white,
              ),
            ),
          ),
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: isOnline ? AppColors.emerald : AppColors.slate,
                shape: BoxShape.circle,
                border: Border.all(
                  color: dotBorderColor,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFallback(double diameter, String initials, Color bgColor) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: (radius * 0.72).clamp(11.0, 24.0),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

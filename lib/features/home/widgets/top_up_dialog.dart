import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../state/app_state.dart';

class TopUpDialog extends StatefulWidget {
  const TopUpDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => const TopUpDialog(),
    );
  }

  @override
  State<TopUpDialog> createState() => _TopUpDialogState();
}

class _TopUpDialogState extends State<TopUpDialog> {
  int _selectedBonus = 10;
  double _selectedPesos = 100.0;
  String _selectedMethod = 'GCash';
  String? _topUpError;

  final List<Map<String, dynamic>> _packages = [
    {'pesos': 50.0, 'coins': 50, 'bonus': 0},
    {'pesos': 100.0, 'coins': 110, 'bonus': 10, 'badge': 'Popular'},
    {'pesos': 250.0, 'coins': 300, 'bonus': 50, 'badge': '+20% Bonus'},
    {'pesos': 500.0, 'coins': 650, 'bonus': 150, 'badge': 'Best Value'},
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    return Dialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.amber.withValues(alpha: 0.16)
                        : AppColors.amberLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.toll_rounded,
                    size: 20,
                    color: isDark ? AppColors.amber : AppColors.amberDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top Up Campus Coins',
                        style: AppTypography.titleMedium.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'For tutoring & shop only (non-withdrawable)',
                        style: TextStyle(color: mutedText, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: mutedText, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Select Coin Package',
              style: TextStyle(
                color: mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            ..._packages.map((pkg) {
              final isSelected = _selectedPesos == pkg['pesos'];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.blurple.withValues(alpha: isDark ? 0.2 : 0.08)
                      : (isDark ? AppColors.darkCanvas : AppColors.canvas),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.blurple : borderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() {
                      _selectedPesos = pkg['pesos'] as double;
                      _selectedBonus = pkg['bonus'] as int;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.toll_rounded,
                          size: 16,
                          color: isSelected
                              ? AppColors.blurple
                              : (isDark ? AppColors.amber : AppColors.amberDark),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(
                                '${(pkg['pesos'] as double).toStringAsFixed(0)} coins${(pkg['bonus'] as int) > 0 ? ' + ${pkg['bonus']} pts' : ''}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected ? AppColors.blurple : primaryText,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (pkg['badge'] != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    pkg['badge'] as String,
                                    style: const TextStyle(
                                      color: AppColors.amberDark,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '₱${(pkg['pesos'] as double).toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? AppColors.blurple : primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              'Payment method',
              style: TextStyle(
                color: mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('GCash', style: TextStyle(fontSize: 12)),
                  selected: _selectedMethod == 'GCash',
                  onSelected: (val) => setState(() => _selectedMethod = 'GCash'),
                  selectedColor: AppColors.blurple.withValues(alpha: 0.2),
                ),
                ChoiceChip(
                  label: const Text('Maya', style: TextStyle(fontSize: 12)),
                  selected: _selectedMethod == 'Maya',
                  onSelected: (val) => setState(() => _selectedMethod = 'Maya'),
                  selectedColor: AppColors.blurple.withValues(alpha: 0.2),
                ),
              ],
            ),
            if (_topUpError != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('topup_error_banner'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.coral.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.coral),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _topUpError!,
                        style: const TextStyle(
                          color: AppColors.coral,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                key: const Key('confirm_topup_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () {
                  final appState = AqentraScope.of(context);
                  final pesosInt = _selectedPesos.round();
                  final success = appState.topUpCoins(
                    pesosInt,
                    bonusPoints: _selectedBonus,
                    method: _selectedMethod,
                  );
                  if (success) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _selectedBonus > 0
                              ? 'Added $pesosInt booking coins + $_selectedBonus Campus Points via $_selectedMethod.'
                              : 'Added $pesosInt booking coins via $_selectedMethod.',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: AppColors.emerald,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    setState(() {
                      _topUpError = appState.errorMessage ??
                          'Unable to complete deposit. Please sign in and try again.';
                    });
                  }
                },
                child: Text(
                  'Deposit ₱${_selectedPesos.toStringAsFixed(0)} for ${_selectedPesos.toStringAsFixed(0)} coins',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

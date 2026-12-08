import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/shop_item_model.dart';
import '../../../state/app_state.dart';

class CampusShopSheet extends StatefulWidget {
  const CampusShopSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const CampusShopSheet(),
    );
  }

  @override
  State<CampusShopSheet> createState() => _CampusShopSheetState();
}

class _CampusShopSheetState extends State<CampusShopSheet> {
  String _selectedCategory = 'All';
  bool _payWithCoins = false;

  IconData _iconForItem(ShopItem item) {
    switch (item.id) {
      case 'item_streak_freeze':
        return Icons.ac_unit_rounded;
      case 'item_xp_booster':
        return Icons.bolt_rounded;
      case 'item_question_boost':
        return Icons.rocket_launch_rounded;
      case 'item_archie_grad_cap':
        return Icons.school_rounded;
      case 'item_deans_list_frame':
        return Icons.workspace_premium_rounded;
      default:
        return item.category == ShopCategory.cosmetic
            ? Icons.auto_awesome_rounded
            : Icons.flash_on_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final cardColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final equippedId = appState.currentUser?.equippedCosmetic;

    final filteredItems = appState.shopItems.where((item) {
      if (_selectedCategory == 'Boosters') return item.category == ShopCategory.booster;
      if (_selectedCategory == 'Cosmetics') return item.category == ShopCategory.cosmetic;
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: mutedText.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.blurple.withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 22,
                    color: AppColors.blurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aqentra Campus Shop',
                        style: AppTypography.titleLarge.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Spend Campus Points or Study Coins on boosters & cosmetics',
                        style: TextStyle(color: mutedText, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: mutedText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Dual-Currency Balance & Payment Selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _payWithCoins ? 'Study Coins Balance' : 'Campus Points (Shop Only)',
                        style: TextStyle(color: mutedText, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _payWithCoins ? Icons.monetization_on_rounded : Icons.stars_rounded,
                            size: 18,
                            color: _payWithCoins ? AppColors.amber : AppColors.blurple,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _payWithCoins
                                ? '${appState.coinsBalance}'
                                : '${appState.campusPointsBalance}',
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            _payWithCoins ? ' coins' : ' pts',
                            style: TextStyle(color: mutedText, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: sheetBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          key: const Key('shop_pay_points_btn'),
                          onTap: () => setState(() => _payWithCoins = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: !_payWithCoins ? AppColors.blurple : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              'Points',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: !_payWithCoins ? Colors.white : mutedText,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          key: const Key('shop_pay_coins_btn'),
                          onTap: () => setState(() => _payWithCoins = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _payWithCoins ? AppColors.amber : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              'Coins',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _payWithCoins ? AppColors.obsidian : mutedText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Category Chips (Boosters & Cosmetics only)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: ['All', 'Boosters', 'Cosmetics'].map((cat) {
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (val) => setState(() => _selectedCategory = cat),
                    selectedColor: AppColors.blurple,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : primaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: isSelected ? AppColors.blurple : borderColor),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: filteredItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final item = filteredItems[idx];
                final isOwned = appState.userInventory.contains(item.id);
                final isEquipped = equippedId == item.id;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isEquipped ? AppColors.amber : borderColor,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCardBg : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _iconForItem(item),
                          size: 22,
                          color: item.category == ShopCategory.cosmetic
                              ? (isDark ? AppColors.amber : AppColors.amberDark)
                              : AppColors.blurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    item.name,
                                    style: TextStyle(
                                      color: primaryText,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (item.badgeText != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: AppColors.coral.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.badgeText!,
                                      style: const TextStyle(
                                        color: AppColors.coral,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.description,
                              style: TextStyle(color: mutedText, fontSize: 11),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (isOwned && item.category == ShopCategory.cosmetic)
                        OutlinedButton(
                          key: Key('equip_item_${item.id}'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isEquipped
                                ? AppColors.amber.withValues(alpha: 0.18)
                                : Colors.transparent,
                            side: BorderSide(
                              color: isEquipped ? AppColors.amber : borderColor,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => appState.equipCosmetic(item.id),
                          child: Text(
                            isEquipped ? 'Equipped' : 'Equip',
                            style: TextStyle(
                              color: isEquipped
                                  ? (isDark ? AppColors.amber : AppColors.amberDark)
                                  : primaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        ElevatedButton(
                          key: Key('buy_item_${item.id}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            final balance = _payWithCoins
                                ? appState.coinsBalance
                                : appState.campusPointsBalance;
                            final unit = _payWithCoins ? 'coins' : 'pts';
                            final currencyName = _payWithCoins ? 'Study Coins' : 'Campus Points';
                            if (balance < item.costCoins) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Not enough $currencyName — need ${item.costCoins} $unit.',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: AppColors.coral,
                                ),
                              );
                              return;
                            }
                            final success = appState.buyShopItem(item, useCoins: _payWithCoins);
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Purchased ${item.name} for ${item.costCoins} $unit.',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: AppColors.emeraldDark,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          child: Text(
                            '${item.costCoins} ${_payWithCoins ? 'coins' : 'pts'}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

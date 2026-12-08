enum ShopCategory { booster, cosmetic }

class ShopItem {
  final String id;
  final String name;
  final String description;
  final int costCoins;
  final String icon;
  final ShopCategory category;
  final String? badgeText;

  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.costCoins,
    required this.icon,
    required this.category,
    this.badgeText,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'costCoins': costCoins,
    'icon': icon,
    'category': category.name,
    'badgeText': badgeText,
  };

  factory ShopItem.fromJson(Map<String, dynamic> json) {
    return ShopItem(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      costCoins: (json['costCoins'] as num).toInt(),
      icon: json['icon'] as String,
      category: ShopCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => ShopCategory.booster,
      ),
      badgeText: json['badgeText'] as String?,
    );
  }
}

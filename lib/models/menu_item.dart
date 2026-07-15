/// Data model representing a menu item in the POS system.
///
/// Each menu item belongs to a category:
/// - **Nasi**: Rice-based dishes (e.g., Nasi Kerabu, Nasi Lemak)
/// - **Lauk**: Side dishes (e.g., Ayam Percik, Ikan Goreng)
/// - **Minuman**: Beverages (e.g., Air Budu, Teh Tarik)
class MenuItem {
  /// Available menu categories.
  static const String categoryNasi = 'Nasi';
  static const String categoryLauk = 'Lauk';
  static const String categoryMinuman = 'Minuman';

  /// All valid categories in display order.
  static const List<String> allCategories = [
    categoryNasi,
    categoryLauk,
    categoryMinuman,
  ];

  /// Unique identifier for the menu item.
  final String itemId;

  /// Display name of the menu item.
  final String itemName;

  /// Price in Malaysian Ringgit (RM).
  final double price;

  /// Category this item belongs to — 'Nasi', 'Lauk', or 'Minuman'.
  final String category;

  /// URL or asset path for the item's image.
  final String imageUrl;

  /// Whether this item is currently available for ordering.
  final bool isAvailable;

  /// Creates a new [MenuItem] instance.
  const MenuItem({
    required this.itemId,
    required this.itemName,
    required this.price,
    required this.category,
    this.imageUrl = '',
    this.isAvailable = true,
  });

  /// Creates a [MenuItem] instance from a Firestore document map.
  ///
  /// The [map] should contain keys: `item_id`, `item_name`, `price`,
  /// `category`, `image_url`, and `is_available`.
  factory MenuItem.fromMap(Map<String, dynamic> map) {
    return MenuItem(
      itemId: map['item_id'] as String? ?? '',
      itemName: map['item_name'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      category: map['category'] as String? ?? categoryNasi,
      imageUrl: map['image_url'] as String? ?? '',
      isAvailable: map['is_available'] as bool? ?? true,
    );
  }

  /// Converts this [MenuItem] instance to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'item_id': itemId,
      'item_name': itemName,
      'price': price,
      'category': category,
      'image_url': imageUrl,
      'is_available': isAvailable,
    };
  }

  /// Creates a copy of this [MenuItem] with the given fields replaced.
  MenuItem copyWith({
    String? itemId,
    String? itemName,
    double? price,
    String? category,
    String? imageUrl,
    bool? isAvailable,
  }) {
    return MenuItem(
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      price: price ?? this.price,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  /// Formatted price string with RM prefix (e.g., 'RM 9.00').
  String get formattedPrice => 'RM ${price.toStringAsFixed(2)}';

  @override
  String toString() {
    return 'MenuItem(itemId: $itemId, itemName: $itemName, price: $price, '
        'category: $category, isAvailable: $isAvailable)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MenuItem && other.itemId == itemId;
  }

  @override
  int get hashCode => itemId.hashCode;
}

import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';

class CartItem {
  final MenuItem menuItem;
  int quantity;
  String specialInstructions;

  CartItem({
    required this.menuItem,
    this.quantity = 1,
    this.specialInstructions = '',
  }) : assert(quantity >= 1, 'Quantity must be at least 1');

  double get subtotal => menuItem.price * quantity;
  String get formattedSubtotal => 'RM ${subtotal.toStringAsFixed(2)}';
  String get itemName => menuItem.itemName;
  String get itemId => menuItem.itemId;
  double get unitPrice => menuItem.price;

  void increment() => quantity++;

  bool decrement() {
    if (quantity > 1) {
      quantity--;
      return false;
    }
    return true;
  }

  CartItem copyWith({
    MenuItem? menuItem,
    int? quantity,
    String? specialInstructions,
  }) {
    return CartItem(
      menuItem: menuItem ?? this.menuItem,
      quantity: quantity ?? this.quantity,
      specialInstructions: specialInstructions ?? this.specialInstructions,
    );
  }

  @override
  String toString() {
    return 'CartItem(itemName: ${menuItem.itemName}, quantity: $quantity, '
        'subtotal: ${subtotal.toStringAsFixed(2)})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItem && other.menuItem.itemId == menuItem.itemId;
  }

  @override
  int get hashCode => menuItem.itemId.hashCode;
}

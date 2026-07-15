import 'package:flutter/foundation.dart';
import 'package:nasi_kerabu_kachi_pos/models/cart_item.dart';
import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// An unmodifiable view of the current cart items.
  List<CartItem> get items => List.unmodifiable(_items);

  /// Total number of individual units in the cart (sums quantities).
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  /// Grand total price of every item × its quantity.
  double get totalPrice => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  /// Whether the cart is empty.
  bool get isEmpty => _items.isEmpty;

  // ---------------------------------------------------------------------------
  // Add / Remove
  // ---------------------------------------------------------------------------

  /// Adds [menuItem] to the cart. If the item already exists its quantity is
  /// incremented by one; otherwise a new [CartItem] with quantity 1 is created.
  void addItem(MenuItem menuItem) {
    final index = _items.indexWhere((ci) => ci.itemId == menuItem.itemId);

    if (index >= 0) {
      // Item already in cart – increment quantity
      final existing = _items[index];
      _items[index] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      // New item
      _items.add(CartItem(menuItem: menuItem, quantity: 1));
    }

    notifyListeners();
  }

  /// Removes the item identified by [itemId] entirely from the cart.
  void removeItem(String itemId) {
    _items.removeWhere((ci) => ci.itemId == itemId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Quantity helpers
  // ---------------------------------------------------------------------------

  /// Sets the quantity of the item identified by [itemId] to [quantity].
  /// If [quantity] is zero or negative the item is removed.
  void updateQuantity(String itemId, int quantity) {
    if (quantity <= 0) {
      removeItem(itemId);
      return;
    }

    final index = _items.indexWhere((ci) => ci.itemId == itemId);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(quantity: quantity);
      notifyListeners();
    }
  }

  /// Increments the quantity of the item identified by [itemId] by one.
  void incrementQuantity(String itemId) {
    final index = _items.indexWhere((ci) => ci.itemId == itemId);
    if (index >= 0) {
      final existing = _items[index];
      _items[index] = existing.copyWith(quantity: existing.quantity + 1);
      notifyListeners();
    }
  }

  /// Decrements the quantity of the item identified by [itemId] by one.
  /// Removes the item entirely if the new quantity would be zero.
  void decrementQuantity(String itemId) {
    final index = _items.indexWhere((ci) => ci.itemId == itemId);
    if (index >= 0) {
      final existing = _items[index];
      if (existing.quantity <= 1) {
        _items.removeAt(index);
      } else {
        _items[index] = existing.copyWith(quantity: existing.quantity - 1);
      }
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Query helpers
  // ---------------------------------------------------------------------------

  /// Returns `true` if the item identified by [itemId] is currently in the cart.
  bool isInCart(String itemId) {
    return _items.any((ci) => ci.itemId == itemId);
  }

  /// Returns the current quantity of the item identified by [itemId], or 0 if
  /// the item is not in the cart.
  int getQuantity(String itemId) {
    final index = _items.indexWhere((ci) => ci.itemId == itemId);
    if (index >= 0) {
      return _items[index].quantity;
    }
    return 0;
  }

  // ---------------------------------------------------------------------------
  // Special instructions
  // ---------------------------------------------------------------------------

  /// Updates the special instructions for a cart item.
  void updateSpecialInstructions(String itemId, String instructions) {
    final index = _items.indexWhere((ci) => ci.itemId == itemId);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(specialInstructions: instructions);
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Clear
  // ---------------------------------------------------------------------------

  /// Removes all items from the cart.
  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}

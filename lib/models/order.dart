import 'package:cloud_firestore/cloud_firestore.dart';

/// Data model representing a completed order in the POS system.
///
/// Each order has a unique [orderId] (UUID) and a sequential [orderNumber]
/// for display purposes (e.g., #068). Orders can be paid via 'Cash' or 'QR'
/// and have a status of 'Done' or 'Void'.
class Order {
  /// Valid payment methods.
  static const String paymentCash = 'Cash';
  static const String paymentQR = 'QR';

  /// Valid order statuses.
  static const String statusDone = 'Done';
  static const String statusVoid = 'Void';

  /// Unique identifier for the order (UUID).
  final String orderId;

  /// Sequential display number (e.g., 68 displays as #068).
  final int orderNumber;

  /// Date and time when the order was placed.
  final DateTime orderDate;

  /// Total price of the order in RM.
  final double totalPrice;

  /// Payment method used — 'Cash' or 'QR'.
  final String paymentMethod;

  /// ID of the staff member who processed the order.
  final String staffId;

  /// Name of the staff member who processed the order.
  final String staffName;

  /// Current status of the order — 'Done' or 'Void'.
  final String status;

  /// List of items included in this order.
  final List<OrderItem> items;

  /// Creates a new [Order] instance.
  const Order({
    required this.orderId,
    required this.orderNumber,
    required this.orderDate,
    required this.totalPrice,
    required this.paymentMethod,
    required this.staffId,
    required this.staffName,
    this.status = statusDone,
    this.items = const [],
  });

  /// Creates an [Order] instance from a Firestore document map.
  ///
  /// Handles both [Timestamp] and [String] types for `order_date`.
  /// The `items` field is expected to be a list of maps.
  factory Order.fromMap(Map<String, dynamic> map) {
    // Parse the order date from Firestore Timestamp or fallback
    DateTime parsedDate;
    final dateValue = map['order_date'];
    if (dateValue is Timestamp) {
      parsedDate = dateValue.toDate();
    } else if (dateValue is String) {
      parsedDate = DateTime.tryParse(dateValue) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    // Parse the items list
    final itemsList = <OrderItem>[];
    final rawItems = map['items'];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          itemsList.add(OrderItem.fromMap(item));
        }
      }
    }

    return Order(
      orderId: map['order_id'] as String? ?? '',
      orderNumber: (map['order_number'] as num?)?.toInt() ?? 0,
      orderDate: parsedDate,
      totalPrice: (map['total_price'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['payment_method'] as String? ?? paymentCash,
      staffId: map['staff_id'] as String? ?? '',
      staffName: map['staff_name'] as String? ?? '',
      status: map['status'] as String? ?? statusDone,
      items: itemsList,
    );
  }

  /// Converts this [Order] instance to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'order_id': orderId,
      'order_number': orderNumber,
      'order_date': Timestamp.fromDate(orderDate),
      'total_price': totalPrice,
      'payment_method': paymentMethod,
      'staff_id': staffId,
      'staff_name': staffName,
      'status': status,
      'items': items.map((item) => item.toMap()).toList(),
    };
  }

  /// Creates a copy of this [Order] with the given fields replaced.
  Order copyWith({
    String? orderId,
    int? orderNumber,
    DateTime? orderDate,
    double? totalPrice,
    String? paymentMethod,
    String? staffId,
    String? staffName,
    String? status,
    List<OrderItem>? items,
  }) {
    return Order(
      orderId: orderId ?? this.orderId,
      orderNumber: orderNumber ?? this.orderNumber,
      orderDate: orderDate ?? this.orderDate,
      totalPrice: totalPrice ?? this.totalPrice,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      status: status ?? this.status,
      items: items ?? this.items,
    );
  }

  /// Formatted order number with leading zeros (e.g., '#068').
  String get formattedOrderNumber => '#${orderNumber.toString().padLeft(3, '0')}';

  /// Formatted total price string with RM prefix (e.g., 'RM 25.50').
  String get formattedTotalPrice => 'RM ${totalPrice.toStringAsFixed(2)}';

  /// Whether this order has been voided.
  bool get isVoided => status == statusVoid;

  /// Whether this order is completed (not voided).
  bool get isDone => status == statusDone;

  /// Total number of individual items in this order.
  int get totalItemCount => items.fold(0, (acc, item) => acc + item.quantity);

  @override
  String toString() {
    return 'Order(orderId: $orderId, orderNumber: $formattedOrderNumber, '
        'totalPrice: $formattedTotalPrice, status: $status, '
        'items: ${items.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Order && other.orderId == orderId;
  }

  @override
  int get hashCode => orderId.hashCode;
}

/// Data model representing a single item within an order.
///
/// This is the persisted version of a cart item, stored as part
/// of the order document in Firestore.
class OrderItem {
  /// The menu item ID this order item refers to.
  final String itemId;

  /// The display name of the item at the time of ordering.
  final String itemName;

  /// The quantity ordered.
  final int quantity;

  /// The subtotal for this item (unit price × quantity).
  final double subtotal;

  /// Optional special instructions (e.g. "no vegetables").
  final String specialInstructions;

  /// Creates a new [OrderItem] instance.
  const OrderItem({
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.subtotal,
    this.specialInstructions = '',
  });

  /// Creates an [OrderItem] instance from a Firestore document map.
  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      itemId: map['item_id'] as String? ?? '',
      itemName: map['item_name'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      specialInstructions: map['special_instructions'] as String? ?? '',
    );
  }

  /// Converts this [OrderItem] instance to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'item_id': itemId,
      'item_name': itemName,
      'quantity': quantity,
      'subtotal': subtotal,
      'special_instructions': specialInstructions,
    };
  }

  /// Formatted subtotal string with RM prefix (e.g., 'RM 18.00').
  String get formattedSubtotal => 'RM ${subtotal.toStringAsFixed(2)}';

  /// The unit price calculated from subtotal and quantity.
  double get unitPrice => quantity > 0 ? subtotal / quantity : 0.0;

  @override
  String toString() {
    return 'OrderItem(itemName: $itemName, quantity: $quantity, '
        'subtotal: ${subtotal.toStringAsFixed(2)})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrderItem &&
        other.itemId == itemId &&
        other.quantity == quantity;
  }

  @override
  int get hashCode => Object.hash(itemId, quantity);
}

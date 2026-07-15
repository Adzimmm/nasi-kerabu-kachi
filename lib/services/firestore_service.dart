import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:uuid/uuid.dart';

import 'package:nasi_kerabu_kachi_pos/models/staff.dart';
import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';
import 'package:nasi_kerabu_kachi_pos/models/order.dart';

/// Service class that handles all Firestore database operations
/// for the Nasi Kerabu Kachi POS system.
///
/// Provides CRUD operations for:
/// - **Staff**: Authentication and management
/// - **Menu Items**: Full menu management with availability toggling
/// - **Orders**: Order creation, retrieval, and voiding
/// - **Reports**: Sales analytics, payment splits, and top-selling items
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  // ─── Collection References ─────────────────────────────────────────

  /// Reference to the 'staff' collection.
  CollectionReference<Map<String, dynamic>> get _staffCollection =>
      _db.collection('staff');

  /// Reference to the 'menu_items' collection.
  CollectionReference<Map<String, dynamic>> get _menuItemsCollection =>
      _db.collection('menu_items');

  /// Reference to the 'orders' collection.
  CollectionReference<Map<String, dynamic>> get _ordersCollection =>
      _db.collection('orders');

  // ═══════════════════════════════════════════════════════════════════
  // STAFF OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Authenticates a staff member by their [staffId], [password], and [role].
  ///
  /// Returns the matching [Staff] object if credentials are valid,
  /// or `null` if no match is found.
  Future<Staff?> getStaffByCredentials(
    String staffId,
    String password,
    String role,
  ) async {
    try {
      final snapshot = await _staffCollection
          .where('staff_id', isEqualTo: staffId)
          .where('password', isEqualTo: password)
          .where('role', isEqualTo: role)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return Staff.fromMap(snapshot.docs.first.data());
    } catch (e) {
      throw FirestoreServiceException('Failed to authenticate staff: $e');
    }
  }

  /// Retrieves all staff members from Firestore.
  ///
  /// Returns a list of [Staff] objects sorted by staff ID.
  Future<List<Staff>> getAllStaff() async {
    try {
      final snapshot =
          await _staffCollection.orderBy('staff_id').get();

      return snapshot.docs
          .map((doc) => Staff.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw FirestoreServiceException('Failed to fetch staff list: $e');
    }
  }

  /// Retrieves a single staff member by their [staffId].
  ///
  /// Returns `null` if not found.
  Future<Staff?> getStaffById(String staffId) async {
    try {
      final snapshot = await _staffCollection
          .where('staff_id', isEqualTo: staffId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return Staff.fromMap(snapshot.docs.first.data());
    } catch (e) {
      throw FirestoreServiceException('Failed to fetch staff: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // STAFF CRUD (Manager use)
  // ═══════════════════════════════════════════════════════════════════

  /// Adds a new staff member to Firestore.
  Future<void> addStaff(Staff staff) async {
    try {
      await _staffCollection.doc(staff.staffId).set(staff.toMap());
    } catch (e) {
      throw FirestoreServiceException('Failed to add staff: $e');
    }
  }

  /// Updates an existing staff member in Firestore.
  Future<void> updateStaff(Staff staff) async {
    try {
      await _staffCollection.doc(staff.staffId).update(staff.toMap());
    } catch (e) {
      throw FirestoreServiceException('Failed to update staff: $e');
    }
  }

  /// Deletes a staff member from Firestore by [staffId].
  Future<void> deleteStaff(String staffId) async {
    try {
      await _staffCollection.doc(staffId).delete();
    } catch (e) {
      throw FirestoreServiceException('Failed to delete staff: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // MENU ITEM OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Retrieves all menu items from Firestore.
  ///
  /// Returns a list of [MenuItem] objects sorted by category and then
  /// by item name.
  Future<List<MenuItem>> getMenuItems() async {
    try {
      final snapshot = await _menuItemsCollection.get();
      final items = snapshot.docs
          .map((doc) => MenuItem.fromMap(doc.data()))
          .toList()
        ..sort((a, b) {
          final cat = a.category.compareTo(b.category);
          return cat != 0 ? cat : a.itemName.compareTo(b.itemName);
        });
      return items;
    } catch (e) {
      throw FirestoreServiceException('Failed to fetch menu items: $e');
    }
  }

  /// Retrieves only available menu items.
  Future<List<MenuItem>> getAvailableMenuItems() async {
    try {
      final snapshot = await _menuItemsCollection
          .where('is_available', isEqualTo: true)
          .get();
      final items = snapshot.docs
          .map((doc) => MenuItem.fromMap(doc.data()))
          .toList()
        ..sort((a, b) {
          final cat = a.category.compareTo(b.category);
          return cat != 0 ? cat : a.itemName.compareTo(b.itemName);
        });
      return items;
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch available menu items: $e');
    }
  }

  /// Adds a new menu item to Firestore.
  ///
  /// If [menuItem.itemId] is empty, a UUID will be generated automatically.
  /// The document ID in Firestore will match the item's [itemId].
  Future<void> addMenuItem(MenuItem menuItem) async {
    try {
      final itemId =
          menuItem.itemId.isEmpty ? _uuid.v4() : menuItem.itemId;
      final item = menuItem.copyWith(itemId: itemId);

      await _menuItemsCollection.doc(itemId).set(item.toMap());
    } catch (e) {
      throw FirestoreServiceException('Failed to add menu item: $e');
    }
  }

  /// Updates an existing menu item in Firestore.
  ///
  /// The [menuItem.itemId] must correspond to an existing document.
  Future<void> updateMenuItem(MenuItem menuItem) async {
    try {
      await _menuItemsCollection
          .doc(menuItem.itemId)
          .update(menuItem.toMap());
    } catch (e) {
      throw FirestoreServiceException('Failed to update menu item: $e');
    }
  }

  /// Deletes a menu item from Firestore by [itemId].
  Future<void> deleteMenuItem(String itemId) async {
    try {
      await _menuItemsCollection.doc(itemId).delete();
    } catch (e) {
      throw FirestoreServiceException('Failed to delete menu item: $e');
    }
  }

  /// Toggles the availability of a menu item.
  ///
  /// If the item is currently available, it becomes unavailable, and
  /// vice versa.
  Future<void> toggleAvailability(String itemId) async {
    try {
      final doc = await _menuItemsCollection.doc(itemId).get();
      if (!doc.exists) {
        throw FirestoreServiceException('Menu item not found: $itemId');
      }

      final currentAvailability =
          doc.data()?['is_available'] as bool? ?? true;
      await _menuItemsCollection
          .doc(itemId)
          .update({'is_available': !currentAvailability});
    } catch (e) {
      if (e is FirestoreServiceException) rethrow;
      throw FirestoreServiceException(
          'Failed to toggle availability: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // ORDER OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Creates a new order in Firestore.
  ///
  /// The [order] is stored as a document with the order's [orderId]
  /// as the document ID. The items list is stored as an embedded array.
  Future<void> createOrder(Order order) async {
    try {
      await _ordersCollection.doc(order.orderId).set(order.toMap());
    } catch (e) {
      throw FirestoreServiceException('Failed to create order: $e');
    }
  }

  /// Retrieves all orders placed today (from midnight to now).
  ///
  /// Returns a list of [Order] objects sorted by order date descending
  /// (most recent first).
  Future<List<Order>> getOrdersForToday() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('order_date',
              isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('order_date', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Order.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch today\'s orders: $e');
    }
  }

  /// Retrieves orders within a date range [startDate] to [endDate].
  ///
  /// Both dates are inclusive. Returns orders sorted by order date
  /// descending.
  Future<List<Order>> getOrdersByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      final end = DateTime(endDate.year, endDate.month, endDate.day)
          .add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('order_date', isLessThan: Timestamp.fromDate(end))
          .orderBy('order_date', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Order.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch orders by date range: $e');
    }
  }

  /// Permanently deletes an order document from Firestore.
  Future<void> deleteOrder(String orderId) async {
    try {
      await _ordersCollection.doc(orderId).delete();
    } catch (e) {
      throw FirestoreServiceException('Failed to delete order: $e');
    }
  }

  /// Marks an order as voided by setting its status to 'Void'.
  ///
  /// The [orderId] must correspond to an existing order document.
  Future<void> voidOrder(String orderId) async {
    try {
      await _ordersCollection
          .doc(orderId)
          .update({'status': Order.statusVoid});
    } catch (e) {
      throw FirestoreServiceException('Failed to void order: $e');
    }
  }

  /// Gets the next sequential order number for today.
  ///
  /// Scans today's orders and returns the next number in sequence.
  /// If no orders exist for today, returns 1.
  Future<int> getNextOrderNumber() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('order_date',
              isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('order_date', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return 1;

      final lastOrderNumber =
          (snapshot.docs.first.data()['order_number'] as num?)?.toInt() ?? 0;
      return lastOrderNumber + 1;
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to get next order number: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // REPORT / ANALYTICS OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Retrieves daily sales totals for the last [n] days.
  ///
  /// Returns a map where keys are dates (at midnight) and values are
  /// the total sales amount for that day. Only counts non-voided orders.
  ///
  /// Example: `{2026-06-19: 150.00, 2026-06-18: 230.50, ...}`
  Future<Map<DateTime, double>> getDailySalesForLastNDays(int n) async {
    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: n - 1));
      final endDate =
          DateTime(now.year, now.month, now.day).add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('order_date', isLessThan: Timestamp.fromDate(endDate))
          .where('status', isEqualTo: Order.statusDone)
          .get();

      // Initialize all days with 0.0
      final salesMap = <DateTime, double>{};
      for (int i = 0; i < n; i++) {
        final day = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: n - 1 - i));
        salesMap[day] = 0.0;
      }

      // Accumulate sales per day
      for (final doc in snapshot.docs) {
        final order = Order.fromMap(doc.data());
        final orderDay = DateTime(
          order.orderDate.year,
          order.orderDate.month,
          order.orderDate.day,
        );
        salesMap[orderDay] = (salesMap[orderDay] ?? 0.0) + order.totalPrice;
      }

      return salesMap;
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch daily sales data: $e');
    }
  }

  /// Retrieves the payment method split for a given [date].
  ///
  /// Returns a map with keys 'Cash' and 'QR', each containing the
  /// total sales amount for that payment method. Only counts
  /// non-voided orders.
  ///
  /// Example: `{'Cash': 120.00, 'QR': 85.50}`
  Future<Map<String, double>> getPaymentMethodSplit(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('order_date', isLessThan: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: Order.statusDone)
          .get();

      final split = <String, double>{
        Order.paymentCash: 0.0,
        Order.paymentQR: 0.0,
      };

      for (final doc in snapshot.docs) {
        final order = Order.fromMap(doc.data());
        final method = order.paymentMethod;
        split[method] = (split[method] ?? 0.0) + order.totalPrice;
      }

      return split;
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch payment method split: $e');
    }
  }

  /// Retrieves the top-selling menu items for a given [date].
  ///
  /// Returns a list of maps with keys `item_name` and `total_quantity`,
  /// sorted by quantity descending, limited to [limit] items.
  /// Only counts non-voided orders.
  ///
  /// Example:
  /// ```dart
  /// [
  ///   {'item_name': 'Nasi Kerabu', 'total_quantity': 25},
  ///   {'item_name': 'Teh Tarik', 'total_quantity': 18},
  /// ]
  /// ```
  Future<List<Map<String, dynamic>>> getTopSellingItems(
    DateTime date, {
    int limit = 5,
  }) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('order_date', isLessThan: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: Order.statusDone)
          .get();

      // Aggregate quantities by item name
      final itemQuantities = <String, int>{};
      for (final doc in snapshot.docs) {
        final order = Order.fromMap(doc.data());
        for (final item in order.items) {
          itemQuantities[item.itemName] =
              (itemQuantities[item.itemName] ?? 0) + item.quantity;
        }
      }

      // Sort by quantity descending and take top N
      final sortedEntries = itemQuantities.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sortedEntries
          .take(limit)
          .map((entry) => <String, dynamic>{
                'item_name': entry.key,
                'total_quantity': entry.value,
              })
          .toList();
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch top selling items: $e');
    }
  }

  /// Retrieves summary statistics for a given [date].
  ///
  /// Returns a map containing:
  /// - `total_sales`: Total revenue (non-voided)
  /// - `total_orders`: Number of completed orders
  /// - `voided_orders`: Number of voided orders
  /// - `average_order`: Average order value
  Future<Map<String, dynamic>> getDailySummary(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _ordersCollection
          .where('order_date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('order_date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      double totalSales = 0.0;
      int totalOrders = 0;
      int voidedOrders = 0;

      for (final doc in snapshot.docs) {
        final order = Order.fromMap(doc.data());
        if (order.isDone) {
          totalSales += order.totalPrice;
          totalOrders++;
        } else if (order.isVoided) {
          voidedOrders++;
        }
      }

      return {
        'total_sales': totalSales,
        'total_orders': totalOrders,
        'voided_orders': voidedOrders,
        'average_order': totalOrders > 0 ? totalSales / totalOrders : 0.0,
      };
    } catch (e) {
      throw FirestoreServiceException(
          'Failed to fetch daily summary: $e');
    }
  }
}

/// Custom exception class for Firestore service errors.
///
/// Wraps underlying exceptions with a descriptive message to provide
/// consistent error handling across the application.
class FirestoreServiceException implements Exception {
  /// The error message describing what went wrong.
  final String message;

  /// Creates a new [FirestoreServiceException] with the given [message].
  const FirestoreServiceException(this.message);

  @override
  String toString() => 'FirestoreServiceException: $message';
}

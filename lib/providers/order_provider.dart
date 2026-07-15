import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:nasi_kerabu_kachi_pos/models/cart_item.dart';
import 'package:nasi_kerabu_kachi_pos/models/order.dart';
import 'package:nasi_kerabu_kachi_pos/services/firestore_service.dart';

class OrderProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final Uuid _uuid = const Uuid();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  List<Order> _orders = [];
  List<Order> _filteredOrders = [];
  bool _isLoading = false;
  String? _errorMessage;
  int _nextOrderNumber = 1;

  // Filters
  String _searchQuery = '';
  String _dateFilter = 'Today';
  String _staffFilter = 'All staff';
  String _paymentFilter = 'All payments';

  // Report data
  List<Map<String, dynamic>> _dailySales = [];
  Map<String, double> _paymentSplit = {};
  List<Map<String, dynamic>> _topItems = [];

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  List<Order> get orders => _orders;
  List<Order> get filteredOrders => _filteredOrders;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get nextOrderNumber => _nextOrderNumber;

  String get searchQuery => _searchQuery;
  String get dateFilter => _dateFilter;
  String get staffFilter => _staffFilter;
  String get paymentFilter => _paymentFilter;

  List<Map<String, dynamic>> get dailySales => _dailySales;
  Map<String, double> get paymentSplit => _paymentSplit;
  List<Map<String, dynamic>> get topItems => _topItems;

  // ---------------------------------------------------------------------------
  // Load orders
  // ---------------------------------------------------------------------------

  /// Loads **all** orders from Firestore (last 30 days).
  Future<void> loadOrders() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startDate = now.subtract(const Duration(days: 30));
      _orders = await _firestoreService.getOrdersByDateRange(startDate, now);
      _orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
      _filteredOrders = List.from(_orders);
      _updateNextOrderNumber();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load orders: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads only today's orders from Firestore.
  Future<void> loadTodayOrders() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _orders = await _firestoreService.getOrdersForToday();
      _orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
      _filteredOrders = List.from(_orders);
      _updateNextOrderNumber();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load today\'s orders: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Create order
  // ---------------------------------------------------------------------------

  /// Creates a new order from the given [items], [paymentMethod], [staffId]
  /// and [staffName]. Returns the created [Order].
  Future<Order> createOrder({
    required List<CartItem> items,
    required String paymentMethod,
    required String staffId,
    required String staffName,
  }) async {
    final orderId = _uuid.v4();
    final now = DateTime.now();
    final totalPrice = items.fold(0.0, (sum, item) => sum + item.subtotal);

    // Convert CartItems to OrderItems
    final orderItems = items.map((cartItem) => OrderItem(
      itemId: cartItem.menuItem.itemId,
      itemName: cartItem.menuItem.itemName,
      quantity: cartItem.quantity,
      subtotal: cartItem.subtotal,
      specialInstructions: cartItem.specialInstructions,
    )).toList();

    final order = Order(
      orderId: orderId,
      orderNumber: _nextOrderNumber,
      orderDate: now,
      totalPrice: totalPrice,
      paymentMethod: paymentMethod,
      staffId: staffId,
      staffName: staffName,
      status: Order.statusDone,
      items: orderItems,
    );

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.createOrder(order);

      // Insert at the beginning so the list stays sorted by newest first.
      _orders.insert(0, order);
      _filteredOrders.insert(0, order);
      _nextOrderNumber++;
      _isLoading = false;
      notifyListeners();
      return order;
    } catch (e) {
      _errorMessage = 'Failed to create order: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Void / delete order
  // ---------------------------------------------------------------------------

  /// Permanently deletes the order identified by [orderId] from Firestore.
  Future<void> deleteOrder(String orderId) async {
    try {
      await _firestoreService.deleteOrder(orderId);
      _orders.removeWhere((o) => o.orderId == orderId);
      _filteredOrders.removeWhere((o) => o.orderId == orderId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete order: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Marks the order identified by [orderId] as voided.
  Future<void> voidOrder(String orderId) async {
    try {
      await _firestoreService.voidOrder(orderId);

      final index = _orders.indexWhere((o) => o.orderId == orderId);
      if (index >= 0) {
        _orders[index] = _orders[index].copyWith(status: Order.statusVoid);
      }

      final filteredIndex =
          _filteredOrders.indexWhere((o) => o.orderId == orderId);
      if (filteredIndex >= 0) {
        _filteredOrders[filteredIndex] =
            _filteredOrders[filteredIndex].copyWith(status: Order.statusVoid);
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to void order: ${e.toString()}';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Search & filters
  // ---------------------------------------------------------------------------

  /// Searches orders whose orderId or staffName contains [query].
  void searchOrders(String query) {
    _searchQuery = query;
    applyFilters();
  }

  void setDateFilter(String filter) {
    _dateFilter = filter;
    applyFilters();
  }

  void setStaffFilter(String filter) {
    _staffFilter = filter;
    applyFilters();
  }

  void setPaymentFilter(String filter) {
    _paymentFilter = filter;
    applyFilters();
  }

  /// Applies all active filters to [_orders] and writes the result into
  /// [_filteredOrders].
  void applyFilters() {
    List<Order> result = List.from(_orders);

    // ---- Date filter -------------------------------------------------------
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_dateFilter == 'Today') {
      result = result.where((o) {
        final d = DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
        return d.isAtSameMomentAs(today);
      }).toList();
    } else if (_dateFilter == 'This Week') {
      final weekStart = today.subtract(Duration(days: today.weekday - 1));
      result = result.where((o) {
        final d = DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
        return !d.isBefore(weekStart) && !d.isAfter(today);
      }).toList();
    } else if (_dateFilter == 'This Month') {
      final monthStart = DateTime(now.year, now.month, 1);
      result = result.where((o) {
        final d = DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
        return !d.isBefore(monthStart) && !d.isAfter(today);
      }).toList();
    }
    // 'All' → no date filtering

    // ---- Staff filter ------------------------------------------------------
    if (_staffFilter != 'All staff') {
      result = result.where((o) => o.staffName == _staffFilter).toList();
    }

    // ---- Payment filter ----------------------------------------------------
    if (_paymentFilter != 'All payments') {
      result =
          result.where((o) => o.paymentMethod == _paymentFilter).toList();
    }

    // ---- Search query ------------------------------------------------------
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((o) {
        final itemNames = o.items.map((i) => i.itemName.toLowerCase()).join(' ');
        return o.formattedOrderNumber.toLowerCase().contains(q) ||
            o.staffName.toLowerCase().contains(q) ||
            o.paymentMethod.toLowerCase().contains(q) ||
            itemNames.contains(q);
      }).toList();
    }

    _filteredOrders = result;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Reports
  // ---------------------------------------------------------------------------

  /// Loads daily sales totals for the last [days] days.
  Future<void> loadDailySales(int days) async {
    try {
      final salesMap = await _firestoreService.getDailySalesForLastNDays(days);

      _dailySales = salesMap.entries.map((e) => <String, dynamic>{
        'date': e.key,
        'total': e.value,
      }).toList();

      // Sort by date ascending
      _dailySales.sort((a, b) =>
          (a['date'] as DateTime).compareTo(b['date'] as DateTime));

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load daily sales: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Calculates the payment method split for a given [date].
  Future<void> loadPaymentSplit(DateTime date) async {
    try {
      _paymentSplit = await _firestoreService.getPaymentMethodSplit(date);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load payment split: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Finds the top-selling items for a given [date], limited to [limit].
  Future<void> loadTopItems(DateTime date, int limit) async {
    try {
      _topItems = await _firestoreService.getTopSellingItems(date, limit: limit);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load top items: ${e.toString()}';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Dashboard computed properties
  // ---------------------------------------------------------------------------

  /// Total sales for today (excluding voided orders).
  double get todayTotalSales {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _orders
        .where((o) {
          final d =
              DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
          return d.isAtSameMomentAs(today) && o.isDone;
        })
        .fold(0.0, (sum, o) => sum + o.totalPrice);
  }

  /// Number of completed orders today.
  int get todayOrderCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _orders.where((o) {
      final d =
          DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
      return d.isAtSameMomentAs(today) && o.isDone;
    }).length;
  }

  /// Number of voided orders today.
  int get todayVoidedCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _orders.where((o) {
      final d =
          DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
      return d.isAtSameMomentAs(today) && o.isVoided;
    }).length;
  }

  /// Average order value today (excluding voided orders).
  double get averageOrderValue {
    final count = todayOrderCount;
    if (count == 0) return 0.0;
    return todayTotalSales / count;
  }

  /// Name of the top-selling item today (by quantity).
  String get topItemName {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final Map<String, int> counts = {};
    for (final order in _orders) {
      final d =
          DateTime(order.orderDate.year, order.orderDate.month, order.orderDate.day);
      if (!d.isAtSameMomentAs(today) || order.isVoided) continue;
      for (final item in order.items) {
        counts[item.itemName] = (counts[item.itemName] ?? 0) + item.quantity;
      }
    }

    if (counts.isEmpty) return '-';

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  /// Total quantity sold of the top item today.
  int get topItemCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final Map<String, int> counts = {};
    for (final order in _orders) {
      final d =
          DateTime(order.orderDate.year, order.orderDate.month, order.orderDate.day);
      if (!d.isAtSameMomentAs(today) || order.isVoided) continue;
      for (final item in order.items) {
        counts[item.itemName] = (counts[item.itemName] ?? 0) + item.quantity;
      }
    }

    if (counts.isEmpty) return 0;

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.value;
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Determines the next order number based on how many orders exist today.
  void _updateNextOrderNumber() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final todayOrders = _orders.where((o) {
      final d =
          DateTime(o.orderDate.year, o.orderDate.month, o.orderDate.day);
      return d.isAtSameMomentAs(today);
    }).length;

    _nextOrderNumber = todayOrders + 1;
  }
}

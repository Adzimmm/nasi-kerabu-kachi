import 'package:flutter/foundation.dart';
import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';
import 'package:nasi_kerabu_kachi_pos/services/firestore_service.dart';

class MenuProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<MenuItem> _menuItems = [];
  String _selectedCategory = 'All';
  bool _isLoading = false;
  String? _errorMessage;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Returns menu items filtered by the currently selected category.
  List<MenuItem> get menuItems {
    if (_selectedCategory == 'All') {
      return _menuItems;
    }
    return _menuItems
        .where((item) => item.category == _selectedCategory)
        .toList();
  }

  /// Returns every menu item regardless of the category filter.
  List<MenuItem> get allMenuItems => _menuItems;

  String get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Derives the list of unique categories from the loaded items,
  /// always including 'All' at the front.
  List<String> get categories {
    final cats = _menuItems.map((item) => item.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  // ---------------------------------------------------------------------------
  // Load
  // ---------------------------------------------------------------------------

  /// Fetches all menu items from Firestore.
  Future<void> loadMenuItems() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _menuItems = await _firestoreService.getMenuItems();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load menu items: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Category filter
  // ---------------------------------------------------------------------------

  /// Sets the active category filter and notifies listeners.
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  /// Adds a new [item] to Firestore and refreshes the local list.
  Future<void> addMenuItem(MenuItem item) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.addMenuItem(item);
      _menuItems.add(item);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to add menu item: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates an existing [item] in Firestore and the local list.
  Future<void> updateMenuItem(MenuItem item) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.updateMenuItem(item);

      final index = _menuItems.indexWhere((mi) => mi.itemId == item.itemId);
      if (index >= 0) {
        _menuItems[index] = item;
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to update menu item: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes the menu item identified by [itemId] from Firestore and the
  /// local list.
  Future<void> deleteMenuItem(String itemId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.deleteMenuItem(itemId);
      _menuItems.removeWhere((mi) => mi.itemId == itemId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete menu item: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggles the availability of the menu item identified by [itemId].
  Future<void> toggleAvailability(String itemId, bool isAvailable) async {
    try {
      final index = _menuItems.indexWhere((mi) => mi.itemId == itemId);
      if (index >= 0) {
        final updatedItem = _menuItems[index].copyWith(isAvailable: isAvailable);
        await _firestoreService.updateMenuItem(updatedItem);
        _menuItems[index] = updatedItem;
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to toggle availability: ${e.toString()}';
      notifyListeners();
    }
  }
}


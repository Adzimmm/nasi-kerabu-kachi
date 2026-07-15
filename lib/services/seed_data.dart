import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:nasi_kerabu_kachi_pos/models/staff.dart';
import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';

/// Service responsible for seeding initial data into Firestore.
///
/// Seeds the following on first run:
/// - 2 staff members (1 Cashier, 1 Manager)
/// - 6 menu items across 3 categories (Nasi, Lauk, Minuman)
///
/// The [checkAndSeedData] method is safe to call multiple times —
/// it will only seed data if the collections are empty.
class SeedDataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Reference to the 'staff' collection.
  CollectionReference<Map<String, dynamic>> get _staffCollection =>
      _db.collection('staff');

  /// Reference to the 'menu_items' collection.
  CollectionReference<Map<String, dynamic>> get _menuItemsCollection =>
      _db.collection('menu_items');

  // ─── Sample Staff Data ─────────────────────────────────────────────

  /// Sample staff members for initial seeding.
  static const List<Staff> _sampleStaff = [
    Staff(
      staffId: 'STF001',
      name: 'Ahmad',
      username: 'ahmad',
      password: '123456',
      role: 'Cashier',
    ),
    Staff(
      staffId: 'MGR001',
      name: 'Siti',
      username: 'MGR001',
      password: '1qaz2wsx',
      role: 'Manager',
    ),
  ];

  // ─── Sample Menu Items Data ────────────────────────────────────────

  /// Sample menu items for initial seeding.
  static const List<MenuItem> _sampleMenuItems = [
    // Nasi category
    MenuItem(
      itemId: 'MENU001',
      itemName: 'Nasi Kerabu',
      price: 9.00,
      category: 'Nasi',
      imageUrl: '',
      isAvailable: true,
    ),
    MenuItem(
      itemId: 'MENU002',
      itemName: 'Nasi Lemak',
      price: 8.00,
      category: 'Nasi',
      imageUrl: '',
      isAvailable: true,
    ),
    // Lauk category
    MenuItem(
      itemId: 'MENU003',
      itemName: 'Ayam Percik',
      price: 5.00,
      category: 'Lauk',
      imageUrl: '',
      isAvailable: true,
    ),
    MenuItem(
      itemId: 'MENU004',
      itemName: 'Ikan Goreng',
      price: 4.00,
      category: 'Lauk',
      imageUrl: '',
      isAvailable: true,
    ),
    // Minuman category
    MenuItem(
      itemId: 'MENU005',
      itemName: 'Air Budu',
      price: 1.50,
      category: 'Minuman',
      imageUrl: '',
      isAvailable: true,
    ),
    MenuItem(
      itemId: 'MENU006',
      itemName: 'Teh Tarik',
      price: 2.00,
      category: 'Minuman',
      imageUrl: '',
      isAvailable: true,
    ),
  ];

  // ─── Seeding Methods ──────────────────────────────────────────────

  /// Seeds the staff collection with sample staff members.
  ///
  /// Creates documents using the staff ID as the document ID to prevent
  /// duplicates. Existing documents with the same ID will be overwritten.
  Future<void> seedStaff() async {
    try {
      final batch = _db.batch();

      for (final staff in _sampleStaff) {
        final docRef = _staffCollection.doc(staff.staffId);
        batch.set(docRef, staff.toMap());
      }

      await batch.commit();
      debugPrint('✅ Seeded ${_sampleStaff.length} staff members');
    } catch (e) {
      debugPrint('❌ Failed to seed staff: $e');
      rethrow;
    }
  }

  /// Seeds the menu_items collection with sample menu items.
  ///
  /// Creates documents using the item ID as the document ID to prevent
  /// duplicates. Existing documents with the same ID will be overwritten.
  Future<void> seedMenuItems() async {
    try {
      final batch = _db.batch();

      for (final item in _sampleMenuItems) {
        final docRef = _menuItemsCollection.doc(item.itemId);
        batch.set(docRef, item.toMap());
      }

      await batch.commit();
      debugPrint('✅ Seeded ${_sampleMenuItems.length} menu items');
    } catch (e) {
      debugPrint('❌ Failed to seed menu items: $e');
      rethrow;
    }
  }

  /// Checks if data already exists in Firestore and seeds if needed.
  ///
  /// This method is safe to call on every app startup. It checks both
  /// the 'staff' and 'menu_items' collections independently:
  /// - If the 'staff' collection is empty, seeds staff data.
  /// - If the 'menu_items' collection is empty, seeds menu item data.
  ///
  /// Returns `true` if any data was seeded, `false` if data already existed.
  Future<bool> checkAndSeedData() async {
    bool didSeed = false;

    try {
      // Check staff collection
      final staffSnapshot = await _staffCollection.limit(1).get();
      if (staffSnapshot.docs.isEmpty) {
        debugPrint('📦 Staff collection is empty. Seeding...');
        await seedStaff();
        didSeed = true;
      } else {
        debugPrint('ℹ️  Staff data already exists. Skipping seed.');
      }

      // Menu items seeding is disabled — manager adds items manually.
      debugPrint('ℹ️  Menu items seeding skipped (manual entry only).');

      if (didSeed) {
        debugPrint('✅ Seed data completed successfully');
      } else {
        debugPrint('ℹ️  All data already exists. No seeding needed.');
      }

      return didSeed;
    } catch (e) {
      debugPrint('❌ Error during data seeding check: $e');
      rethrow;
    }
  }

  /// Force re-seeds all data, overwriting any existing documents.
  ///
  /// ⚠️ Use with caution — this will overwrite existing staff and
  /// menu item documents with sample data.
  Future<void> forceReseedAll() async {
    debugPrint('⚠️  Force re-seeding all data...');
    await seedStaff();
    await seedMenuItems();
    debugPrint('✅ Force re-seed completed');
  }
}

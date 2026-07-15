import 'package:flutter/foundation.dart';
import 'package:nasi_kerabu_kachi_pos/models/staff.dart';
import 'package:nasi_kerabu_kachi_pos/services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  Staff? _currentStaff;
  bool _isLoading = false;
  String? _errorMessage;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  Staff? get currentStaff => _currentStaff;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentStaff != null;
  bool get isManager => _currentStaff?.role == 'Manager';
  String? get errorMessage => _errorMessage;

  // ---------------------------------------------------------------------------
  // Login
  // ---------------------------------------------------------------------------

  /// Authenticates a staff member by [staffId], [password] and [role].
  ///
  /// Returns `true` when login succeeds, `false` otherwise.
  /// Sets [errorMessage] with a human-readable reason on failure.
  Future<bool> login(String staffId, String password, String role) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Validate inputs --------------------------------------------------
      if (staffId.trim().isEmpty) {
        _errorMessage = 'Please enter your Staff ID';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (password.trim().isEmpty) {
        _errorMessage = 'Please enter your password';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Look up staff document from Firestore ----------------------------
      final Staff? staff =
          await _firestoreService.getStaffById(staffId.trim());

      if (staff == null) {
        _errorMessage = 'Staff ID not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Verify password --------------------------------------------------
      if (staff.password != password) {
        _errorMessage = 'Incorrect password';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Verify role ------------------------------------------------------
      if (staff.role != role) {
        _errorMessage = 'Invalid role selected for this account';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Success ----------------------------------------------------------
      _currentStaff = staff;
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Login failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------------------

  void logout() {
    _currentStaff = null;
    _errorMessage = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Clears any displayed error message without triggering a rebuild.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

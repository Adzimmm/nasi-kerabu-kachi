import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'sidebar.dart';
import 'top_bar.dart';

/// The main layout shell for every authenticated screen in the POS app.
///
/// Structure:
/// ```
/// ┌──────────────────────────────────────────┐
/// │  TopBar (full width, 48px)               │
/// ├──────────┬───────────────────────────────┤
/// │ Sidebar  │  body (content area)          │
/// │  88px    │  background #E6E6E6           │
/// │          │                               │
/// └──────────┴───────────────────────────────┘
/// ```
///
/// Navigation is driven by [currentIndex] and the optional [onNavigate]
/// callback.  If [onNavigate] is `null`, the scaffold uses a built-in
/// Navigator replacement based on the provided index.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.currentIndex,
    required this.body,
    required this.staffName,
    required this.staffRole,
    required this.onNavigate,
  });

  /// Currently selected sidebar index (0 = Dash, 1 = Orders, 2 = Sales, 3 = Menu).
  final int currentIndex;

  /// The screen content to display in the main area.
  final Widget body;

  /// Display name of the logged-in staff member.
  final String staffName;

  /// Role of the logged-in staff member (`'Cashier'` or `'Manager'`).
  final String staffRole;

  /// Called when the user taps a sidebar navigation item.
  final ValueChanged<int> onNavigate;

  void _handleLogout(BuildContext context) {
    context.read<AuthProvider>().logout();
    Navigator.of(context).pushReplacementNamed('/login');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // No session after reload → kick back to login immediately.
    if (!auth.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/login');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          // ── Top bar (full width) ──
          TopBar(
            staffName: staffName,
            staffRole: staffRole,
          ),

          // ── Sidebar + content ──
          Expanded(
            child: Row(
              children: [
                // Sidebar
                Sidebar(
                  currentIndex: currentIndex,
                  onItemSelected: onNavigate,
                  staffRole: staffRole,
                  onLogout: () => _handleLogout(context),
                ),

                // Main content area
                Expanded(
                  child: Container(
                    color: AppColors.background,
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

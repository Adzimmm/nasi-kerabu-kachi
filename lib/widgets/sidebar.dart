import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

class _SidebarItem {
  final IconData icon;
  final String label;
  final bool managerOnly;

  const _SidebarItem({
    required this.icon,
    required this.label,
    this.managerOnly = false,
  });
}

/// 88px-wide vertical sidebar for the POS app.
///
/// Index mapping (fired by [onItemSelected]):
///   0 = Dashboard  (Manager only)
///   1 = Cashier
///   2 = History
///   3 = Report
///   4 = Team       (Manager only)
///   5 = Menu       (Manager only)
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
    required this.staffRole,
    required this.onLogout,
  });

  final int currentIndex;
  final ValueChanged<int> onItemSelected;
  final String staffRole;
  final VoidCallback onLogout;

  static const List<_SidebarItem> _allItems = [
    _SidebarItem(icon: Icons.dashboard_rounded,    label: 'Dash',    managerOnly: true),
    _SidebarItem(icon: Icons.point_of_sale_rounded, label: 'Cashier'),
    _SidebarItem(icon: Icons.history_rounded,       label: 'History'),
    _SidebarItem(icon: Icons.bar_chart_rounded,     label: 'Report'),
    _SidebarItem(icon: Icons.people_rounded,        label: 'Team',    managerOnly: true),
    _SidebarItem(icon: Icons.restaurant_menu_rounded, label: 'Menu',  managerOnly: true),
  ];

  @override
  Widget build(BuildContext context) {
    final bool isManager = staffRole.toLowerCase() == 'manager';

    final List<MapEntry<int, _SidebarItem>> visibleItems = [];
    for (var i = 0; i < _allItems.length; i++) {
      final item = _allItems[i];
      if (!item.managerOnly || isManager) {
        visibleItems.add(MapEntry(i, item));
      }
    }

    return Container(
      width: AppSizes.sidebarWidth,
      color: AppColors.sidebar,
      child: Column(
        children: [
          const SizedBox(height: 24),
          for (var vi = 0; vi < visibleItems.length; vi++) ...[
            // Divider before the first managerOnly item that follows a
            // non-managerOnly item (e.g. before Team).
            if (vi > 0 &&
                visibleItems[vi].value.managerOnly &&
                !visibleItems[vi - 1].value.managerOnly)
              _buildDivider(),
            _NavTile(
              icon: visibleItems[vi].value.icon,
              label: visibleItems[vi].value.label,
              isActive: currentIndex == visibleItems[vi].key,
              onTap: () => onItemSelected(visibleItems[vi].key),
            ),
          ],
          const Spacer(),

          // Logout button
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: InkWell(
              onTap: onLogout,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 64,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.logout, size: 22, color: Colors.white70),
                    const SizedBox(height: 4),
                    Text(
                      'Logout',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Container(
        height: 2,
        decoration: BoxDecoration(
          color: AppColors.gold,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color iconColor = isActive ? AppColors.navy : Colors.white70;
    final Color textColor = isActive ? AppColors.navy : Colors.white70;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: 64,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppColors.gold : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

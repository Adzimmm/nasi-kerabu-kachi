import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';

class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalRows,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final int totalRows;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Text(
            'Page ${currentPage + 1} of $totalPages',
            style: GoogleFonts.inter(
                fontSize: 12, color: AppColors.textSecondary),
          ),
          const Spacer(),
          _pageBtn(
            icon: Icons.keyboard_double_arrow_left,
            onTap: currentPage > 0 ? () => onPageChanged(0) : null,
          ),
          const SizedBox(width: 4),
          ..._visiblePages().map(
            (p) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: p == -1
                  ? Text('...',
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.textMuted))
                  : _pageNumBtn(p),
            ),
          ),
          const SizedBox(width: 4),
          _pageBtn(
            icon: Icons.keyboard_double_arrow_right,
            onTap: currentPage < totalPages - 1
                ? () => onPageChanged(totalPages - 1)
                : null,
          ),
        ],
      ),
    );
  }

  List<int> _visiblePages() {
    if (totalPages <= 5) return List.generate(totalPages, (i) => i);
    if (currentPage <= 2) {
      return [0, 1, 2, -1, totalPages - 1];
    } else if (currentPage >= totalPages - 3) {
      return [0, -1, totalPages - 3, totalPages - 2, totalPages - 1];
    }
    return [0, -1, currentPage - 1, currentPage, currentPage + 1, -1, totalPages - 1];
  }

  Widget _pageNumBtn(int page) {
    final isActive = page == currentPage;
    return InkWell(
      onTap: isActive ? null : () => onPageChanged(page),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isActive ? AppColors.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text(
            '${page + 1}',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              color: isActive ? AppColors.navy : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageBtn({required IconData icon, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap != null ? AppColors.navy : AppColors.textMuted,
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';

/// Full-width navy top bar displaying the app brand on the left and staff
/// information with a live clock on the right.
class TopBar extends StatefulWidget {
  const TopBar({
    super.key,
    required this.staffName,
    required this.staffRole,
  });

  /// Display name of the currently logged-in staff member.
  final String staffName;

  /// Role string (e.g. `'Cashier'` or `'Manager'`).
  final String staffRole;

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  late Timer _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String formattedTime = DateFormat('hh:mm:ss a').format(_now);
    final String formattedDate = DateFormat('dd MMM yyyy').format(_now);

    return Container(
      height: AppSizes.topBarHeight,
      color: AppColors.navy,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // ── Left: brand ──
          const Text(
            '●',
            style: TextStyle(color: AppColors.gold, fontSize: 14),
          ),
          const SizedBox(width: 8),
          Text(
            'Nasi Kerabu Kachi POS',
            style: GoogleFonts.inter(
              color: AppColors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),

          const Spacer(),

          // ── Right: staff info + live clock ──
          Text(
            '${widget.staffName} (${widget.staffRole})',
            style: GoogleFonts.inter(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 1,
            height: 20,
            color: Colors.white24,
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formattedTime,
                style: GoogleFonts.inter(
                  color: AppColors.gold,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                formattedDate,
                style: GoogleFonts.inter(
                  color: AppColors.gold.withValues(alpha: 0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

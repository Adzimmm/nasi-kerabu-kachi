import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// A reusable statistics card used on the Dashboard and Sales screens.
///
/// Displays a small uppercase [label] at the top, a prominent [value], and an
/// optional [subtitle].  A coloured left-side accent strip and matching label
/// colour give each card a distinct visual identity.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.labelColor = AppColors.gold,
    this.accentColor,
  });

  /// Short uppercase label shown at the top of the card (e.g. "TOTAL SALES").
  final String label;

  /// Primary display value (e.g. "RM 1,234.00" or "42").
  final String value;

  /// Optional secondary text shown below the value.
  final String? subtitle;

  /// Colour used for the label text.  Defaults to [AppColors.gold].
  final Color labelColor;

  /// Colour of the left-side accent border.  Falls back to [labelColor] when
  /// not provided.
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final Color accent = accentColor ?? labelColor;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
        border: Border.all(color: AppColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
        child: Row(
          children: [
            // Left accent strip
            Container(
              width: 4,
              constraints: const BoxConstraints(minHeight: 80),
              color: accent,
            ),

            // Content
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Label
                    Text(
                      label.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: labelColor,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Value
                    Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),

                    // Subtitle (optional)
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

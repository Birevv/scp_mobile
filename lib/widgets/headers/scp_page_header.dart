import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants/app_colors.dart';
import 'header_background_pattern.dart';

/// Standardized page header shared across main SCP Mobile screens.
///
/// Renders the `#203F91` header surface with bottom radius `24`, title,
/// subtitle (`studentName • className`), and optional `#079F92` cycle badge.
class ScpPageHeader extends StatelessWidget {
  /// The page title displayed at the top of the header.
  final String title;

  /// The name of the signed-in student or user.
  final String studentName;

  /// The active class or assignment label.
  final String className;

  /// The active cycle label, such as `'Putaran 1'` or `'Putaran 2'`.
  final String? cycleLabel;

  /// Whether the cycle badge is visible in the header.
  final bool showCycleBadge;

  /// An optional widget placed before the title, such as a back button.
  final Widget? leading;

  /// An optional action widget placed on the trailing side of the header.
  final Widget? actionButton;

  /// An optional widget displayed below the subtitle, such as filter pills.
  final Widget? bottomChild;

  const ScpPageHeader({
    super.key,
    required this.title,
    required this.studentName,
    required this.className,
    this.cycleLabel,
    this.showCycleBadge = true,
    this.leading,
    this.actionButton,
    this.bottomChild,
  });

  /// The formatted subtitle combining [studentName] and [className].
  String get formattedSubtitle {
    final cleanName = studentName.trim();
    final cleanClass = className.trim();
    if (cleanName.isNotEmpty && cleanClass.isNotEmpty) {
      return '$cleanName • $cleanClass';
    } else if (cleanName.isNotEmpty) {
      return cleanName;
    } else {
      return cleanClass;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final effectiveTop = topPad > 0 ? topPad + 18.0 : 20.0;
    final bool shouldDisplayBadge = showCycleBadge &&
        cycleLabel != null &&
        cycleLabel!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.pageHeaderBackground,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        child: Stack(
          children: [
            // Background Curved Geometry Pattern (Design System Resmi)
            const Positioned.fill(
              child: HeaderBackgroundPattern(),
            ),
            // Foreground Content
            Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: effectiveTop,
                bottom: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (leading != null) ...[
                        leading!,
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Row Title + Badge Putaran
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                      height: 1.25,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (shouldDisplayBadge) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.pageHeaderBadge,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      cycleLabel!.trim(),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        height: 1.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Subtitle: Nama Siswa • Kelas
                            Text(
                              formattedSubtitle,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: 0.9),
                                letterSpacing: 0.1,
                                height: 1.25,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (actionButton != null) ...[
                        const SizedBox(width: 8),
                        actionButton!,
                      ],
                    ],
                  ),
                  if (bottomChild != null) ...[
                    const SizedBox(height: 14),
                    bottomChild!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alias for uppercase notation compatibility with [ScpPageHeader].
typedef SCPPageHeader = ScpPageHeader;


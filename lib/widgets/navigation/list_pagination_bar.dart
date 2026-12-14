import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';

/// Default page size for all mobile history lists so screens stay compact.
const int kHistoryPageSize = 5;

int computeTotalPages(int totalItems, {int pageSize = kHistoryPageSize}) {
  if (totalItems <= 0 || pageSize <= 0) return 1;
  return (totalItems / pageSize).ceil();
}

int clampPage(int page, int totalPages) {
  if (totalPages <= 1) return 1;
  return page.clamp(1, totalPages);
}

List<T> paginateItems<T>(
  List<T> items, {
  required int page,
  int pageSize = kHistoryPageSize,
}) {
  if (items.isEmpty || pageSize <= 0) return const [];
  final totalPages = computeTotalPages(items.length, pageSize: pageSize);
  final safePage = clampPage(page, totalPages);
  final start = (safePage - 1) * pageSize;
  final end = math.min(start + pageSize, items.length);
  return items.sublist(start, end);
}

/// Compact, accessible pagination bar (`Sebelumnya` / `Hal X / Y` / `Berikutnya`)
/// designed for narrow mobile viewports (320px+) with >= 44px tap targets.
class ListPaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int? totalItems;
  final int pageSize;
  final bool isLoading;
  final ValueChanged<int> onPageChanged;

  const ListPaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    this.totalItems,
    this.pageSize = kHistoryPageSize,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) {
      return const SizedBox.shrink();
    }

    final safePage = clampPage(currentPage, totalPages);
    final canPrev = !isLoading && safePage > 1;
    final canNext = !isLoading && safePage < totalPages;

    String? rangeLabel;
    if (totalItems != null && totalItems! > 0) {
      final start = ((safePage - 1) * pageSize) + 1;
      final end = math.min(safePage * pageSize, totalItems!);
      rangeLabel = '$start-$end dari $totalItems';
    }

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactWidth = constraints.maxWidth < 340;
          final prevText = isCompactWidth ? 'Sblm' : 'Sebelumnya';
          final nextText = isCompactWidth ? 'Lanjut' : 'Berikutnya';

          return Row(
            children: [
              _PaginationActionButton(
                label: prevText,
                icon: Icons.chevron_left_rounded,
                iconLeading: true,
                compact: isCompactWidth,
                enabled: canPrev,
                onPressed: canPrev ? () => onPageChanged(safePage - 1) : null,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryIndigo,
                          ),
                        )
                      else
                        Text(
                          'Hal $safePage / $totalPages',
                          style: AppTypography.cardTitle.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      if (rangeLabel != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          rangeLabel,
                          style: AppTypography.microBadge.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _PaginationActionButton(
                label: nextText,
                icon: Icons.chevron_right_rounded,
                iconLeading: false,
                compact: isCompactWidth,
                enabled: canNext,
                onPressed: canNext ? () => onPageChanged(safePage + 1) : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PaginationActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool iconLeading;
  final bool compact;
  final bool enabled;
  final VoidCallback? onPressed;

  const _PaginationActionButton({
    required this.label,
    required this.icon,
    required this.iconLeading,
    required this.compact,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = enabled ? AppColors.brandPrimary : AppColors.textTertiary;
    final bgColor = enabled
        ? AppColors.brandPrimary.withValues(alpha: 0.08)
        : AppColors.background;
    final borderColor = enabled
        ? AppColors.brandPrimary.withValues(alpha: 0.25)
        : AppColors.border;

    return Semantics(
      button: true,
      enabled: enabled,
      label: iconLeading ? 'Halaman sebelumnya' : 'Halaman berikutnya',
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (iconLeading) ...[
                  Icon(icon, size: compact ? 16 : 18, color: fgColor),
                  const SizedBox(width: 2),
                ],
                Text(
                  label,
                  style: AppTypography.labelButton.copyWith(
                    fontSize: compact ? 11.5 : 12,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
                if (!iconLeading) ...[
                  const SizedBox(width: 2),
                  Icon(icon, size: compact ? 16 : 18, color: fgColor),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

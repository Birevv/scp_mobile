import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';

enum AlertType { success, warning, error, info }

class AlertCard extends StatelessWidget {
  final String message;
  final String? title;
  final AlertType type;
  final VoidCallback? onClose;
  final Widget? action;

  static const Map<AlertType, Color> _bgColors = {
    AlertType.success: AppColors.alertGreenBg,
    AlertType.warning: AppColors.alertAmberBg,
    AlertType.error: AppColors.alertRedBg,
    AlertType.info: AppColors.alertBlueBg,
  };

  static const Map<AlertType, Color> _textColors = {
    AlertType.success: Color(0xFF065F46),
    AlertType.warning: Color(0xFFB45309),
    AlertType.error: Color(0xFF991B1B),
    AlertType.info: Color(0xFF0C4A6E),
  };

  static const Map<AlertType, Color> _iconColors = {
    AlertType.success: AppColors.successHadir,
    AlertType.warning: AppColors.warningSakit,
    AlertType.error: AppColors.errorAlpa,
    AlertType.info: AppColors.infoIzin,
  };

  const AlertCard({
    super.key,
    required this.message,
    this.title,
    required this.type,
    this.onClose,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _bgColors[type],
        borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
        border: Border.all(
          color: _iconColors[type]!.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _iconColors[type],
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: _getAlertIcon(type),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(
                        title!,
                        style: AppTypography.cardTitle.copyWith(
                          color: _textColors[type],
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      message,
                      style: AppTypography.smallHint.copyWith(
                        color: _textColors[type],
                      ),
                    ),
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  tooltip: 'Tutup',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: Icon(Icons.close, size: 18, color: _textColors[type]),
                ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            action!,
          ],
        ],
      ),
    );
  }

  Widget _getAlertIcon(AlertType type) => switch (type) {
        AlertType.success =>
          const Icon(Icons.check_circle, color: Colors.white, size: 18),
        AlertType.warning =>
          const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
        AlertType.error =>
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
        AlertType.info =>
          const Icon(Icons.info_outline, color: Colors.white, size: 18),
      };
}

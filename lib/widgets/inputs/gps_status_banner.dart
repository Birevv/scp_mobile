import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../services/location_service.dart';

/// Banner status GPS untuk form kamera jurnal (Jurnal PKL & Jurnal Mengajar).
/// Menampilkan alamat lokasi + koordinat dengan aksi Perbarui GPS atau buka Pengaturan.
class GpsStatusBanner extends StatelessWidget {
  final GpsLocationData location;
  final VoidCallback onRefresh;

  const GpsStatusBanner({
    super.key,
    required this.location,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isReady = location.status == GpsFetchStatus.ready;
    final isLoading = location.status == GpsFetchStatus.loading;
    final isWarning = location.status == GpsFetchStatus.denied ||
        location.status == GpsFetchStatus.deniedForever ||
        location.status == GpsFetchStatus.serviceDisabled ||
        location.status == GpsFetchStatus.unavailable;

    final Color bgColor;
    final Color borderColor;
    final Color fgColor;

    if (isReady) {
      bgColor = AppColors.statusApprovedBg;
      borderColor = AppColors.statusHadir.withValues(alpha: 0.35);
      fgColor = AppColors.statusApprovedText;
    } else if (isWarning) {
      bgColor = AppColors.statusPendingBg;
      borderColor = AppColors.statusWarning.withValues(alpha: 0.45);
      fgColor = AppColors.statusPendingText;
    } else {
      bgColor = AppColors.background;
      borderColor = AppColors.border;
      fgColor = AppColors.textSecondary;
    }

    final coordsText = location.formattedCoordinates;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: isLoading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fgColor,
                    ),
                  )
                : Icon(
                    isReady
                        ? Icons.location_on_rounded
                        : (isWarning
                            ? Icons.location_off_rounded
                            : Icons.my_location_rounded),
                    size: 18,
                    color: fgColor,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  location.primaryText,
                  style: AppTypography.smallHint.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                if (coordsText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    coordsText,
                    style: AppTypography.smallHint.copyWith(
                      color: fgColor.withValues(alpha: 0.85),
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ],
                if (location.status == GpsFetchStatus.deniedForever ||
                    location.status == GpsFetchStatus.serviceDisabled) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () {
                      if (location.status == GpsFetchStatus.deniedForever) {
                        LocationService.openAppSettings();
                      } else {
                        LocationService.openLocationSettings();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        location.status == GpsFetchStatus.deniedForever
                            ? 'Buka Pengaturan Izin'
                            : 'Aktifkan GPS Perangkat',
                        style: AppTypography.smallHint.copyWith(
                          color: AppColors.brandPrimary,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: TextButton(
              onPressed: isLoading ? null : onRefresh,
              style: TextButton.styleFrom(
                foregroundColor: fgColor,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: fgColor.withValues(alpha: 0.25)),
                ),
              ),
              child: Text(
                isLoading ? 'Mencari...' : 'Perbarui GPS',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/header_with_gradient.dart';

class SiswaPklJournalListScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onBack;
  final void Function({DateTime? initialDate, PklJournal? editingJournal})
      onOpenInput;

  const SiswaPklJournalListScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onOpenInput,
  });

  @override
  State<SiswaPklJournalListScreen> createState() =>
      _SiswaPklJournalListScreenState();
}

class _SiswaPklJournalListScreenState extends State<SiswaPklJournalListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.fetchStudentPklJournalsData();
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Hadir':
        return AppColors.statusHadir;
      case 'Sakit':
        return AppColors.statusSakit;
      case 'Izin':
        return AppColors.statusIzin;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'Hadir':
        return AppColors.statusHadir.withValues(alpha: 0.12);
      case 'Sakit':
        return AppColors.statusSakit.withValues(alpha: 0.12);
      case 'Izin':
        return AppColors.statusIzin.withValues(alpha: 0.12);
      default:
        return AppColors.border;
    }
  }

  void _showPhotoPreview(BuildContext context, String imageUrl, String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Foto gagal dimuat',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 48,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pkl = state.pklStatus;
    final journals = state.pklJournals;
    final canCreate = pkl.isActive && (pkl.canFillToday || pkl.hasUnfilledYesterday);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryIndigo,
        onRefresh: () async {
          await Future.wait([
            state.fetchStudentDashboardData(),
            state.fetchStudentPklJournalsData(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeaderWithGradient(
                isDashboard: false,
                userName: 'Jurnal PKL',
                userSubtitle: pkl.eventTitle ?? 'Praktik Kerja Lapangan',
                leading: IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (pkl.isActive) ...[
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.lightTealBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.work_outline_rounded,
                                    color: AppColors.secondaryTeal,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pkl.eventTitle ?? 'Periode PKL Aktif',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${pkl.startDate ?? '-'} s/d ${pkl.endDate ?? '-'}',
                                        style: AppTypography.smallHint,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Total Terisi: ${pkl.filledCount} hari',
                                    style: AppTypography.cardTitle.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pkl.hasFilledToday
                                        ? AppColors.statusHadir
                                            .withValues(alpha: 0.12)
                                        : AppColors.statusPendingBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    pkl.hasFilledToday
                                        ? 'Hari Ini Terisi'
                                        : 'Belum Diisi Hari Ini',
                                    style: AppTypography.smallHint.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: pkl.hasFilledToday
                                          ? AppColors.statusHadir
                                          : AppColors.statusWarning,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (pkl.deadlineLabel != null &&
                                !pkl.hasFilledToday) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                pkl.deadlineLabel!,
                                style: AppTypography.smallHint.copyWith(
                                  color: AppColors.statusWarning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (canCreate) ...[
                              const SizedBox(height: AppSpacing.md),
                              PrimaryButton(
                                label: 'Isi Jurnal PKL',
                                icon: Icons.edit_note_rounded,
                                onPressed: () {
                                  final targetDate = pkl.pendingDates.isNotEmpty
                                      ? DateTime.tryParse(
                                          pkl.pendingDates.first.date,
                                        )
                                      : DateTime.now();
                                  widget.onOpenInput(initialDate: targetDate);
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    Text(
                      'Riwayat Jurnal PKL',
                      style: AppTypography.sectionTitle,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    if (state.isLoadingPklJournals && journals.isEmpty)
                      const DataLoadingCard(
                        message: 'Memuat riwayat jurnal PKL...',
                      )
                    else if (state.pklJournalsError != null && journals.isEmpty)
                      DataErrorCard(
                        title: 'Gagal Memuat Jurnal PKL',
                        message: state.pklJournalsError!,
                        onRetry: () => state.fetchStudentPklJournalsData(),
                      )
                    else if (journals.isEmpty)
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.assignment_outlined,
                                size: 40,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Belum Ada Jurnal PKL',
                                style: AppTypography.cardTitle,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Catat kegiatan harian Anda selama periode PKL sebelum batas waktu 1 hari berakhir.',
                                style: AppTypography.smallHint,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...journals.map((item) {
                        final color = _statusColor(item.status);
                        final bg = _statusBg(item.status);
                        final resolvedPhotoUrl =
                            state.apiService.resolveMediaUrl(item.photoUrl);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: SoftCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.dateFormatted,
                                      style: AppTypography.cardTitle,
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (item.workMode != null &&
                                            item.workMode!.isNotEmpty) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryIndigo
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              item.workMode!,
                                              style: AppTypography.smallHint
                                                  .copyWith(
                                                color: AppColors.primaryIndigo,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: bg,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            item.status,
                                            style:
                                                AppTypography.smallHint.copyWith(
                                              color: color,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (item.workplaceName != null &&
                                    item.workplaceName!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.business_outlined,
                                        size: 14,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          item.workplaceName!,
                                          style:
                                              AppTypography.smallHint.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  item.activityDescription,
                                  style: AppTypography.bodyText,
                                ),
                                if (item.notes != null &&
                                    item.notes!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Catatan: ${item.notes}',
                                    style: AppTypography.smallHint,
                                  ),
                                ],
                                if (resolvedPhotoUrl != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  GestureDetector(
                                    onTap: () => _showPhotoPreview(
                                      context,
                                      resolvedPhotoUrl,
                                      'Bukti Foto PKL - ${item.dateFormatted}',
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        width: double.infinity,
                                        height: 160,
                                        color: AppColors.background,
                                        child: Image.network(
                                          resolvedPhotoUrl,
                                          fit: BoxFit.cover,
                                          loadingBuilder: (context, child, progress) {
                                            if (progress == null) return child;
                                            return const Center(
                                              child: SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            );
                                          },
                                          errorBuilder: (context, error, stackTrace) {
                                            return Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.broken_image_outlined,
                                                    color: AppColors.textSecondary,
                                                    size: 28,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Foto bukti tidak dapat dimuat',
                                                    style: AppTypography.smallHint,
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                if (item.canEditNow) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () => widget.onOpenInput(
                                        editingJournal: item,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Ubah Jurnal'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

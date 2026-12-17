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

class IndustriDashboardScreen extends StatelessWidget {
  final AppState state;
  final ValueChanged<String> onNavigate;
  final ValueChanged<PklJournal>? onOpenJournalDetail;

  const IndustriDashboardScreen({
    super.key,
    required this.state,
    required this.onNavigate,
    this.onOpenJournalDetail,
  });

  @override
  Widget build(BuildContext context) {
    final user = state.currentUser;
    final summary = state.industrySummary;
    final dudis = state.industryDudis;
    final recentPending = state.industryRecentPendingJournals;
    final dudiLabel = state.primaryDudiName.isNotEmpty
        ? state.primaryDudiName
        : 'Mitra Industri PKL';

    final cleanIdentifier = user.identifier.trim();
    final hasValidIdentifier =
        cleanIdentifier.isNotEmpty && cleanIdentifier != '-';
    final subtitleText = hasValidIdentifier
        ? 'Pembimbing Industri • $cleanIdentifier'
        : 'Pembimbing Industri';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryIndigo,
        onRefresh: () async {
          await Future.wait([
            state.fetchIndustryDashboardData(),
            state.fetchIndustryJournalsData(validationStatus: 'pending'),
            state.fetchIndustryPlacementsData(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeaderWithGradient(
                isDashboard: true,
                greeting: 'Selamat bertugas,',
                userName: user.name,
                userSubtitle: subtitleText,
                avatarUrl: user.avatarUrl,
                badgeText: 'Mitra DUDI PKL',
                secondaryBadgeText: dudiLabel,
                secondaryBadgeIcon: Icons.business_rounded,
                onAvatarTap: () => onNavigate('profile'),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.dashboardError != null) ...[
                      DataErrorCard(
                        title: 'Gagal Memuat Data Dashboard',
                        message: state.dashboardError!,
                        onRetry: () => state.fetchIndustryDashboardData(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ] else if (state.isLoadingDashboard &&
                        dudis.isEmpty &&
                        summary.totalStudents == 0) ...[
                      const DataLoadingCard(
                        message: 'Memuat ringkasan PKL industri...',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // 1. Prioritas utama: Antrean validasi jurnal yang menunggu
                    if (summary.pendingJournals > 0) ...[
                      _PendingValidationBanner(
                        pendingCount: summary.pendingJournals,
                        onOpenQueue: () => onNavigate('industri_journals'),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // 2. Ringkasan Kehadiran PKL Hari Ini
                    SoftCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      borderRadius: AppSpacing.radiusLarge,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kehadiran PKL Hari Ini',
                                      style: AppTypography.sectionTitle,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      state.currentDateLabel,
                                      style: AppTypography.smallHint,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.lightIndigoBg,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusSmall,
                                  ),
                                ),
                                child: Text(
                                  '${summary.todaySubmittedCount}/${summary.totalStudents} Kirim',
                                  style: AppTypography.microBadge.copyWith(
                                    color: AppColors.primaryIndigo,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: _CompactStatTile(
                                  label: 'Hadir',
                                  value: '${summary.todayHadir}',
                                  accentColor: AppColors.statusHadir,
                                  bgColor: AppColors.statusApprovedBg,
                                  textColor: AppColors.statusApprovedText,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _CompactStatTile(
                                  label: 'Izin',
                                  value: '${summary.todayIzin}',
                                  accentColor: AppColors.statusIzin,
                                  bgColor: AppColors.alertBlueBg,
                                  textColor: AppColors.primaryIndigo,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _CompactStatTile(
                                  label: 'Sakit',
                                  value: '${summary.todaySakit}',
                                  accentColor: AppColors.statusSakit,
                                  bgColor: AppColors.statusPendingBg,
                                  textColor: AppColors.statusPendingText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // 3. Ringkasan Validasi Jurnal & Penilaian Raport PKL
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryActionCard(
                            icon: Icons.fact_check_outlined,
                            iconBg: AppColors.lightTealBg,
                            iconColor: AppColors.secondaryTeal,
                            title: 'Jurnal Disetujui',
                            value: '${summary.approvedJournals}',
                            subtitle: summary.rejectedJournals > 0
                                ? '${summary.rejectedJournals} perlu revisi'
                                : '${summary.pendingJournals} menunggu',
                            onTap: () => onNavigate('industri_journals'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _SummaryActionCard(
                            icon: Icons.workspace_premium_outlined,
                            iconBg: AppColors.lightIndigoBg,
                            iconColor: AppColors.primaryIndigo,
                            title: 'Raport PKL',
                            value:
                                '${summary.assessedStudents}/${summary.totalStudents}',
                            subtitle: summary.unassessedStudents > 0
                                ? '${summary.unassessedStudents} belum dinilai'
                                : 'Semua siswa dinilai',
                            onTap: () => onNavigate('industri_students'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // 4. Antrean Jurnal Menunggu Validasi Terbaru
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Menunggu Validasi Terbaru',
                          style: AppTypography.sectionTitle,
                        ),
                        TextButton(
                          onPressed: () => onNavigate('industri_journals'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(
                            'Lihat Semua',
                            style: AppTypography.labelButton.copyWith(
                              color: AppColors.primaryBlue,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    if (recentPending.isEmpty)
                      DataEmptyCard(
                        icon: Icons.check_circle_outline_rounded,
                        title: 'Tidak Ada Jurnal Menunggu',
                        subtitle:
                            'Seluruh jurnal kegiatan siswa PKL di instansi Anda sudah divalidasi.',
                        action: OutlinedButton.icon(
                          onPressed: () => onNavigate('industri_journals'),
                          icon: const Icon(Icons.history_rounded, size: 18),
                          label: const Text('Buka Riwayat Jurnal'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: AppColors.primaryIndigo,
                            side: const BorderSide(color: AppColors.border),
                          ),
                        ),
                      )
                    else
                      Column(
                        children: recentPending.map((journal) {
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            child: _RecentPendingJournalCard(
                              journal: journal,
                              onTap: () {
                                if (onOpenJournalDetail != null) {
                                  onOpenJournalDetail!(journal);
                                } else {
                                  onNavigate('industri_journals');
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),

                    // 5. Informasi DUDI / Instansi yang Dikelola
                    if (dudis.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Instansi / DUDI Binaan',
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...dudis.map((dudi) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: SoftCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            borderRadius: AppSpacing.radiusMedium,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.lightIndigoBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.apartment_rounded,
                                    color: AppColors.primaryIndigo,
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
                                        dudi.name,
                                        style: AppTypography.cardTitle,
                                      ),
                                      if (dudi.address != null &&
                                          dudi.address!.trim().isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          dudi.address!,
                                          style: AppTypography.smallHint,
                                        ),
                                      ],
                                      if (dudi.contactPerson != null &&
                                          dudi.contactPerson!
                                              .trim()
                                              .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'PIC: ${dudi.contactPerson}',
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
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

class _PendingValidationBanner extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onOpenQueue;

  const _PendingValidationBanner({
    required this.pendingCount,
    required this.onOpenQueue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.alertAmberBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLarge),
        border: Border.all(
          color: AppColors.statusSakit.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.statusSakit.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.pending_actions_rounded,
                  color: AppColors.statusPendingText,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$pendingCount Jurnal Menunggu Validasi',
                      style: AppTypography.cardTitle.copyWith(
                        color: AppColors.statusPendingText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Periksa kegiatan siswa PKL dan berikan persetujuan atau permintaan revisi.',
                      style: AppTypography.smallHint.copyWith(
                        color: AppColors.statusPendingText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Periksa Jurnal Menunggu',
            icon: Icons.fact_check_rounded,
            backgroundColor: AppColors.primaryIndigo,
            onPressed: onOpenQueue,
          ),
        ],
      ),
    );
  }
}

class _CompactStatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;
  final Color bgColor;
  final Color textColor;

  const _CompactStatTile({
    required this.label,
    required this.value,
    required this.accentColor,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTypography.tabularFigure.copyWith(
              fontSize: 20,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  const _SummaryActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppSpacing.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: AppTypography.tabularFigure.copyWith(
              fontSize: 22,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: AppTypography.cardTitle.copyWith(fontSize: 13.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RecentPendingJournalCard extends StatelessWidget {
  final PklJournal journal;
  final VoidCallback onTap;

  const _RecentPendingJournalCard({
    required this.journal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusEnum = AttendanceStatus.fromString(journal.status);

    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppSpacing.radiusMedium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      journal.studentName ?? 'Siswa PKL',
                      style: AppTypography.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${journal.classroomName ?? '-'} • ${journal.dateFormatted}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusEnum.bgColor,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                ),
                child: Text(
                  journal.workMode != null && journal.workMode!.isNotEmpty
                      ? '${journal.status} • ${journal.workMode}'
                      : journal.status,
                  style: AppTypography.microBadge.copyWith(
                    color: statusEnum.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            journal.activityDescription.isNotEmpty
                ? journal.activityDescription
                : 'Tidak ada uraian kegiatan.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

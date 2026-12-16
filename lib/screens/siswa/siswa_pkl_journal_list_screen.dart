import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/cards/on_demand_photo_card.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/header_with_gradient.dart';
import '../../widgets/navigation/list_pagination_bar.dart';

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
  final ScrollController _scrollController = ScrollController();
  int _localPage = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.fetchStudentPklJournalsData(
        page: 1,
        perPage: kHistoryPageSize,
      );
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _onPageChanged(int targetPage, {required bool useServerPagination}) {
    if (useServerPagination) {
      widget.state.fetchStudentPklJournalsData(
        page: targetPage,
        perPage: kHistoryPageSize,
      );
    } else {
      setState(() => _localPage = targetPage);
    }
    _scrollToTop();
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

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pkl = state.pklStatus;
    final journals = state.pklJournals;
    final useServerPagination = state.pklJournalsLastPage > 1;
    final totalPages = useServerPagination
        ? state.pklJournalsLastPage
        : computeTotalPages(journals.length);
    final currentPage = useServerPagination
        ? clampPage(state.pklJournalsCurrentPage, totalPages)
        : clampPage(_localPage, totalPages);
    final totalItems = useServerPagination
        ? state.pklJournalsTotal
        : journals.length;
    final visibleJournals = useServerPagination
        ? journals
        : paginateItems(journals, page: currentPage);
    final canCreate = pkl.isActive && (pkl.canFillToday || pkl.hasUnfilledYesterday);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryIndigo,
        onRefresh: () async {
          setState(() => _localPage = 1);
          await Future.wait([
            state.fetchStudentDashboardData(),
            state.fetchStudentPklJournalsData(
              page: 1,
              perPage: kHistoryPageSize,
            ),
          ]);
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeaderWithGradient(
                isDashboard: false,
                userName: 'Jurnal PKL',
                userSubtitle: pkl.eventTitle ?? 'Praktik Kerja Lapangan',
                leading: IconButton(
                  tooltip: 'Kembali',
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
                    else ...[
                      ...visibleJournals.map((item) {
                        final color = _statusColor(item.status);
                        final bg = _statusBg(item.status);
                        final resolvedPhotoUrls = item.allPhotoUrls
                            .map((u) => state.apiService.resolveMediaUrl(u))
                            .whereType<String>()
                            .toList();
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
                                if (resolvedPhotoUrls.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  OnDemandPhotoGallery(
                                    apiService: state.apiService,
                                    photoUrls: resolvedPhotoUrls,
                                    title:
                                        'Bukti Foto PKL - ${item.dateFormatted}',
                                    compact: true,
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
                      ListPaginationBar(
                        currentPage: currentPage,
                        totalPages: totalPages,
                        totalItems: totalItems,
                        isLoading: state.isLoadingPklJournals,
                        onPageChanged: (page) => _onPageChanged(
                          page,
                          useServerPagination: useServerPagination,
                        ),
                      ),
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

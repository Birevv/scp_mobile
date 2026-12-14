import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../utils/month_period_helper.dart';
import '../../widgets/headers/header_with_gradient.dart';
import '../../widgets/cards/on_demand_photo_card.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/navigation/list_pagination_bar.dart';

class GuruJournalHistoryScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback? onBack;
  final void Function(TeachingJournal journal)? onEditJournal;
  final DateTime? referenceDate;

  const GuruJournalHistoryScreen({
    super.key,
    required this.state,
    this.onBack,
    this.onEditJournal,
    this.referenceDate,
  });

  @override
  State<GuruJournalHistoryScreen> createState() => _GuruJournalHistoryScreenState();
}

class _GuruJournalHistoryScreenState extends State<GuruJournalHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  late final List<MonthPeriodOption> _monthOptions;
  late MonthPeriodOption _selectedPeriod;
  CycleType? _selectedCycle;
  int _localPage = 1;

  @override
  void initState() {
    super.initState();
    _monthOptions = MonthPeriodHelper.generateOptions(
      referenceDate: widget.referenceDate,
    );
    _selectedPeriod = MonthPeriodHelper.currentMonthOption(
      referenceDate: widget.referenceDate,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reloadJournals(page: 1);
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

  void _reloadJournals({
    MonthPeriodOption? period,
    CycleType? cycle,
    int page = 1,
  }) {
    final targetCycle = cycle ?? _selectedCycle ?? widget.state.activeCycle;
    final targetPeriod = period ?? _selectedPeriod;
    widget.state.fetchTeacherJournalsData(
      cycle: targetCycle,
      month: targetPeriod.month,
      year: targetPeriod.year,
      page: page,
      perPage: kHistoryPageSize,
    );
  }

  void _onCycleSelected(CycleType cycle) {
    setState(() {
      _selectedCycle = cycle;
      _localPage = 1;
    });
    _reloadJournals(cycle: cycle, page: 1);
  }

  void _onPageChanged(int targetPage, {required bool useServerPagination}) {
    if (useServerPagination) {
      _reloadJournals(page: targetPage);
    } else {
      setState(() => _localPage = targetPage);
    }
    _scrollToTop();
  }

  @override
  Widget build(BuildContext context) {
    final journals = widget.state.teachingJournals;
    final useServerPagination = widget.state.teachingJournalsLastPage > 1;
    final totalPages = useServerPagination
        ? widget.state.teachingJournalsLastPage
        : computeTotalPages(journals.length);
    final currentPage = useServerPagination
        ? clampPage(widget.state.teachingJournalsCurrentPage, totalPages)
        : clampPage(_localPage, totalPages);
    final totalItems = useServerPagination
        ? widget.state.teachingJournalsTotal
        : journals.length;
    final visibleJournals = useServerPagination
        ? journals
        : paginateItems(journals, page: currentPage);
    final currentCycle = _selectedCycle ?? widget.state.activeCycle;
    final isCurrentSystemActive = currentCycle == widget.state.activeCycle;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header with Gradient
          HeaderWithGradient(
            userName: 'Riwayat Jurnal Mengajar',
            userSubtitle: widget.state.currentUser.name,
            badgeText: currentCycle.label,
            leading: widget.onBack != null
                ? IconButton(
                    tooltip: 'Kembali',
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: widget.onBack,
                  )
                : null,
          ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryIndigo,
              onRefresh: () {
                setState(() => _localPage = 1);
                return widget.state.fetchTeacherJournalsData(
                  cycle: currentCycle,
                  month: _selectedPeriod.month,
                  year: _selectedPeriod.year,
                  page: 1,
                  perPage: kHistoryPageSize,
                );
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  // Selector Putaran Pembelajaran (Auto-Sync Website + Opsi Putaran 1 & 2)
                  Row(
                    children: CycleType.values.map((cycle) {
                      final isSelected = currentCycle == cycle;
                      final isSystemActive = widget.state.activeCycle == cycle;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: cycle == CycleType.values.first ? 6 : 0,
                            left: cycle == CycleType.values.last ? 6 : 0,
                          ),
                          child: InkWell(
                            onTap: () => _onCycleSelected(cycle),
                            borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.brandPrimary : Colors.white,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                                border: Border.all(
                                  color: isSelected ? AppColors.brandPrimary : AppColors.border,
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.brandPrimary.withValues(alpha: 0.22),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      cycle.label,
                                      style: AppTypography.cardTitle.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected ? Colors.white : AppColors.textPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isSystemActive) ...[
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.white.withValues(alpha: 0.22)
                                            : AppColors.statusApprovedBg,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: isSelected
                                              ? Colors.white.withValues(alpha: 0.4)
                                              : AppColors.statusSuccess.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Text(
                                        'Aktif',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? Colors.white
                                              : AppColors.statusApprovedText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // Indikator Siklus Putaran Aktif (Otomatis dari Sistem / Website)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isCurrentSystemActive ? AppColors.lightIndigoBg : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                      border: Border.all(
                        color: isCurrentSystemActive
                            ? AppColors.lightIndigoBorder
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: isCurrentSystemActive
                                ? AppColors.brandPrimary
                                : const Color(0xFFD97706),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Icon(
                            isCurrentSystemActive ? Icons.autorenew_rounded : Icons.info_outline_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            Text(
                              isCurrentSystemActive
                                  ? '${currentCycle.label} (Aktif di Sistem)'
                                  : '${currentCycle.label} (Pratinjau)',
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isCurrentSystemActive
                                    ? AppColors.brandNavy
                                    : const Color(0xFF92400E),
                              ),
                            ),
                              const SizedBox(height: 1),
                              Text(
                                isCurrentSystemActive
                                    ? 'Siklus otomatis disinkronkan dengan website kurikulum.'
                                    : 'Menampilkan riwayat ${currentCycle.label}. Siklus aktif di website saat ini: ${widget.state.activeCycle.label}.',
                                style: AppTypography.caption.copyWith(
                                  fontSize: 10.5,
                                  color: isCurrentSystemActive
                                      ? AppColors.textSecondary
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),
                  // Month Dropdown & Cycle Selector
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<MonthPeriodOption>(
                              value: _selectedPeriod,
                              isExpanded: true,
                              items: _monthOptions
                                  .map((option) => DropdownMenuItem<MonthPeriodOption>(
                                        value: option,
                                        child: Text(
                                          option.label,
                                          style: AppTypography.bodyText,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null && val != _selectedPeriod) {
                                  setState(() {
                                    _selectedPeriod = val;
                                    _localPage = 1;
                                  });
                                  _reloadJournals(period: val, page: 1);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  Text('Daftar Jurnal Terisi', style: AppTypography.sectionTitle),
                  const SizedBox(height: AppSpacing.sm),

                  if (widget.state.isLoadingJournals && journals.isEmpty) ...[
                    const DataLoadingCard(
                      message: 'Memuat riwayat jurnal mengajar...',
                    ),
                  ] else if (widget.state.journalsError != null && journals.isEmpty) ...[
                    DataErrorCard(
                      message: widget.state.journalsError!,
                      onRetry: () => _reloadJournals(),
                    ),
                  ] else if (journals.isEmpty) ...[
                    SoftCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          child: Text(
                            _selectedPeriod.isAll
                                ? 'Belum ada riwayat jurnal pada ${currentCycle.label}.'
                                : 'Belum ada riwayat jurnal pada ${_selectedPeriod.label} untuk ${currentCycle.label}.',
                            style: AppTypography.smallHint,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleJournals.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final j = visibleJournals[index];

                        return SoftCard(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.alertGreenBg,
                                      borderRadius:
                                          BorderRadius.circular(AppSpacing.radiusMedium),
                                    ),
                                    child: const Icon(
                                      Icons.assignment_turned_in,
                                      color: AppColors.successHadir,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          j.subjectName,
                                          style: AppTypography.cardTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${j.className} • ${j.date.day}/${j.date.month}/${j.date.year}',
                                          style: AppTypography.smallHint.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        if (j.timeSlot.isNotEmpty)
                                          Text(
                                            j.timeSlot,
                                            style: AppTypography.microBadge.copyWith(
                                              color: AppColors.primaryBlue,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius:
                                      BorderRadius.circular(AppSpacing.radiusSmall),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Materi Pembelajaran:',
                                      style: AppTypography.microBadge.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      j.topic,
                                      style: AppTypography.smallHint.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              // Attendance summary pills
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _buildTag('Hadir: ${j.presentCount}', AppColors.alertGreenBg, AppColors.successHadir),
                                  _buildTag('Izin: ${j.permissionCount}', AppColors.alertBlueBg, AppColors.infoIzin),
                                  _buildTag('Sakit: ${j.sickCount}', AppColors.alertAmberBg, AppColors.warningSakit),
                                  _buildTag('Alpa: ${j.absentCount}', AppColors.alertRedBg, AppColors.errorAlpa),
                                ],
                              ),
                              if (j.photoUrl != null && j.photoUrl!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                OnDemandPhotoCard(
                                  apiService: widget.state.apiService,
                                  rawPhotoUrl: j.photoUrl!,
                                  title: 'Foto Dokumentasi KBM',
                                  compact: true,
                                ),
                              ],
                              if (widget.onEditJournal != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                SizedBox(
                                  width: double.infinity,
                                  height: 44,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primaryIndigo,
                                      side: const BorderSide(
                                        color: AppColors.primaryIndigo,
                                        width: 1.2,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusMedium,
                                        ),
                                      ),
                                    ),
                                    onPressed: () => widget.onEditJournal!(j),
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    label: Text(
                                      'Edit Jurnal',
                                      style: AppTypography.labelButton.copyWith(
                                        color: AppColors.primaryIndigo,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    ListPaginationBar(
                      currentPage: currentPage,
                      totalPages: totalPages,
                      totalItems: totalItems,
                      isLoading: widget.state.isLoadingJournals,
                      onPageChanged: (page) => _onPageChanged(
                        page,
                        useServerPagination: useServerPagination,
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
      ),
      child: Text(
        text,
        style: AppTypography.microBadge.copyWith(color: textColor),
      ),
    );
  }
}

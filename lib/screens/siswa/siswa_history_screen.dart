import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../utils/month_period_helper.dart';
import '../../widgets/headers/scp_page_header.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/buttons/pill_button.dart';
import '../../widgets/navigation/list_pagination_bar.dart';

class SiswaHistoryScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback? onBack;
  final DateTime? referenceDate;

  const SiswaHistoryScreen({
    super.key,
    required this.state,
    this.onBack,
    this.referenceDate,
  });

  @override
  State<SiswaHistoryScreen> createState() => _SiswaHistoryScreenState();
}

class _SiswaHistoryScreenState extends State<SiswaHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  late final List<MonthPeriodOption> _monthOptions;
  late MonthPeriodOption _selectedPeriod;
  String _selectedFilterStatus = 'Semua';
  int _currentPage = 1;

  final List<String> _filterStatuses = ['Semua', 'Hadir', 'Izin', 'Sakit', 'Alpa'];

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
      _reloadHistory();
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

  void _reloadHistory({MonthPeriodOption? period}) {
    final targetPeriod = period ?? _selectedPeriod;
    widget.state.fetchStudentHistoryData(
      month: targetPeriod.month,
      year: targetPeriod.year,
    );
  }

  void _onMonthChanged(MonthPeriodOption? val) {
    if (val == null || val == _selectedPeriod) return;
    setState(() {
      _selectedPeriod = val;
      _currentPage = 1;
    });
    _reloadHistory(period: val);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.state.currentUser;
    final allHistory = widget.state.personalHistory;

    final filtered = allHistory.where((item) {
      if (_selectedFilterStatus == 'Semua') return true;
      return item.status.label.toLowerCase() == _selectedFilterStatus.toLowerCase();
    }).toList();

    final totalPages = computeTotalPages(filtered.length);
    final safePage = clampPage(_currentPage, totalPages);
    final visibleHistory = paginateItems(filtered, page: safePage);

    int hadir = allHistory.where((h) => h.status == AttendanceStatus.hadir).length;
    int izin = allHistory.where((h) => h.status == AttendanceStatus.izin).length;
    int sakit = allHistory.where((h) => h.status == AttendanceStatus.sakit).length;
    int alpa = allHistory.where((h) => h.status == AttendanceStatus.alpa).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Standardized SCP Page Header
          ScpPageHeader(
            title: 'Riwayat Kehadiran',
            studentName: user.name,
            className: user.className,
            cycleLabel: null,
            showCycleBadge: false,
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
                setState(() => _currentPage = 1);
                return widget.state.fetchStudentHistoryData(
                  month: _selectedPeriod.month,
                  year: _selectedPeriod.year,
                );
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.state.historyError != null) ...[
                      DataErrorCard(
                        title: 'Gagal Memuat Riwayat',
                        message: widget.state.historyError!,
                        onRetry: () => _reloadHistory(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  // Month Dropdown Filter
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, color: AppColors.primaryBlue, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Text('Periode:', style: AppTypography.cardTitle),
                      const SizedBox(width: AppSpacing.sm),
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
                              onChanged: _onMonthChanged,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Mini Status Counter Pills
                  Row(
                    children: [
                      _buildCounterBadge('Hadir', hadir, AppColors.alertGreenBg, AppColors.successHadir),
                      const SizedBox(width: 6),
                      _buildCounterBadge('Izin', izin, AppColors.alertBlueBg, AppColors.infoIzin),
                      const SizedBox(width: 6),
                      _buildCounterBadge('Sakit', sakit, AppColors.alertAmberBg, AppColors.warningSakit),
                      const SizedBox(width: 6),
                      _buildCounterBadge('Alpa', alpa, AppColors.alertRedBg, AppColors.errorAlpa),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Filter Status Pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filterStatuses.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: PillButton(
                            label: s,
                            isActive: _selectedFilterStatus == s,
                            onPressed: () => setState(() {
                              _selectedFilterStatus = s;
                              _currentPage = 1;
                            }),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // History List
                  Text(
                    'Catatan Presensi Harian',
                    style: AppTypography.sectionTitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  if (widget.state.isLoadingHistory && allHistory.isEmpty) ...[
                    const DataLoadingCard(
                      message: 'Memuat riwayat kehadiran...',
                    ),
                  ] else if (filtered.isEmpty) ...[
                    SoftCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            _selectedPeriod.isAll
                                ? 'Tidak ada catatan presensi untuk filter $_selectedFilterStatus.'
                                : 'Tidak ada catatan presensi pada ${_selectedPeriod.label} untuk filter $_selectedFilterStatus.',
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
                      itemCount: visibleHistory.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = visibleHistory[index];

                        return SoftCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: item.status.bgColor,
                                  borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                                ),
                                child: Center(
                                  child: Text(
                                    item.status.label.substring(0, 1).toUpperCase(),
                                    style: AppTypography.cardTitle.copyWith(
                                      color: item.status.color,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.subject,
                                            style: AppTypography.cardTitle.copyWith(fontSize: 14),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: item.status.bgColor,
                                            borderRadius:
                                                BorderRadius.circular(AppSpacing.radiusSmall),
                                          ),
                                          child: Text(
                                            item.status.label,
                                            style: AppTypography.microBadge.copyWith(
                                              color: item.status.color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item.date.day}/${item.date.month}/${item.date.year} • ${item.time}',
                                      style: AppTypography.smallHint.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                    Text(
                                      'Guru: ${item.teacherName}',
                                      style: AppTypography.smallHint.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    if (item.leaveReason != null && item.leaveReason!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius:
                                              BorderRadius.circular(AppSpacing.radiusSmall),
                                        ),
                                        child: Text(
                                          'Catatan: ${item.leaveReason}',
                                          style: AppTypography.microBadge.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    ListPaginationBar(
                      currentPage: safePage,
                      totalPages: totalPages,
                      totalItems: filtered.length,
                      onPageChanged: (page) {
                        setState(() => _currentPage = page);
                        _scrollToTop();
                      },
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

  Widget _buildCounterBadge(String label, int count, Color bg, Color text) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: AppTypography.sectionTitle.copyWith(color: text, fontSize: 16),
            ),
            Text(
              label,
              style: AppTypography.microBadge.copyWith(color: text),
            ),
          ],
        ),
      ),
    );
  }
}

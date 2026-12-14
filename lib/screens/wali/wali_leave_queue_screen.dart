import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/headers/header_with_gradient.dart';
import '../../widgets/inputs/search_bar.dart';
import '../../widgets/buttons/pill_button.dart';
import '../../widgets/lists/leave_request_card.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/navigation/list_pagination_bar.dart';

class WaliLeaveQueueScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback? onBack;
  final ValueChanged<LeaveRequest> onSelectDetail;

  const WaliLeaveQueueScreen({
    super.key,
    required this.state,
    this.onBack,
    required this.onSelectDetail,
  });

  @override
  State<WaliLeaveQueueScreen> createState() => _WaliLeaveQueueScreenState();
}

class _WaliLeaveQueueScreenState extends State<WaliLeaveQueueScreen> {
  final ScrollController _scrollController = ScrollController();
  String _activeTab = 'Menunggu';
  String _searchQuery = '';
  int _currentPage = 1;

  final List<String> _tabs = ['Menunggu', 'Disetujui', 'Ditolak'];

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

  String _buildHeaderSubtitle() {
    final user = widget.state.currentUser;
    final assigned = widget.state.assignedClassrooms;
    final summaryClass = widget.state.homeroomSummary.classroomName.trim();
    final userClass = user.className.trim();

    if (user.role == UserRole.guruBk) {
      if (assigned.length > 1) {
        return 'Guru BK • ${assigned.length} Kelas Binaan';
      }
      if (assigned.length == 1) {
        return 'Guru BK • ${assigned.first.name}';
      }
      if (summaryClass.isNotEmpty && summaryClass != '-') {
        return 'Guru BK • $summaryClass';
      }
      return 'Guru BK • Antrean Surat';
    }

    final resolvedClass = (summaryClass.isNotEmpty && summaryClass != '-')
        ? summaryClass
        : ((userClass.isNotEmpty && userClass != '-') ? userClass : '');

    if (resolvedClass.isNotEmpty) {
      return 'Wali Kelas $resolvedClass • Antrean Surat';
    }
    return 'Wali Kelas • Antrean Surat';
  }

  @override
  Widget build(BuildContext context) {
    final allRequests = widget.state.leaveRequests;

    final filtered = allRequests.where((req) {
      bool statusMatches = false;
      if (_activeTab == 'Menunggu') statusMatches = req.status == LeaveStatus.pending;
      if (_activeTab == 'Disetujui') statusMatches = req.status == LeaveStatus.approved;
      if (_activeTab == 'Ditolak') statusMatches = req.status == LeaveStatus.rejected;

      if (!statusMatches) return false;

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final nameMatches = req.studentName.toLowerCase().contains(q);
        final nisnMatches = req.nisn.toLowerCase().contains(q);
        final classMatches = req.className.toLowerCase().contains(q);
        return nameMatches || nisnMatches || classMatches;
      }

      return true;
    }).toList();

    final totalPages = computeTotalPages(filtered.length);
    final safePage = clampPage(_currentPage, totalPages);
    final visibleRequests = paginateItems(filtered, page: safePage);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header with Gradient
          HeaderWithGradient(
            userName: 'Verifikasi Izin Siswa',
            userSubtitle: _buildHeaderSubtitle(),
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
                return widget.state.fetchHomeroomLeavesData();
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // AppSearchBar
                    AppSearchBar(
                      hintText: 'Cari nama siswa, kelas, atau NISN...',
                      onChanged: (val) => setState(() {
                        _searchQuery = val.trim();
                        _currentPage = 1;
                      }),
                    ),

                  const SizedBox(height: AppSpacing.md),

                  // Segmented Tabs
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _tabs.map((tab) {
                        final isSelected = _activeTab == tab;
                        int count = 0;
                        if (tab == 'Menunggu') {
                          count = allRequests.where((r) => r.status == LeaveStatus.pending).length;
                        }
                        if (tab == 'Disetujui') {
                          count = allRequests.where((r) => r.status == LeaveStatus.approved).length;
                        }
                        if (tab == 'Ditolak') {
                          count = allRequests.where((r) => r.status == LeaveStatus.rejected).length;
                        }

                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: PillButton(
                            label: tab,
                            count: '$count',
                            isActive: isSelected,
                            activeColor: tab == 'Menunggu'
                                ? AppColors.warningSakit
                                : (tab == 'Disetujui'
                                    ? AppColors.successHadir
                                    : AppColors.errorAlpa),
                            onPressed: () => setState(() {
                              _activeTab = tab;
                              _currentPage = 1;
                            }),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Section Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Antrean $_activeTab',
                          style: AppTypography.sectionTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${filtered.length} Pengajuan',
                        style: AppTypography.smallHint.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (widget.state.isLoadingLeaves && allRequests.isEmpty) ...[
                    const DataLoadingCard(
                      message: 'Memuat daftar pengajuan izin siswa...',
                    ),
                  ] else if (widget.state.leavesError != null && allRequests.isEmpty) ...[
                    DataErrorCard(
                      title: 'Gagal Memuat Pengajuan Izin',
                      message: widget.state.leavesError!,
                      onRetry: () => widget.state.fetchHomeroomLeavesData(),
                    ),
                  ] else if (filtered.isEmpty) ...[
                    if (widget.state.leavesError != null) ...[
                      DataErrorCard(
                        title: 'Gagal Memperbarui Data',
                        message: widget.state.leavesError!,
                        onRetry: () => widget.state.fetchHomeroomLeavesData(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SoftCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.folder_open_outlined,
                                size: 48,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'Tidak Ada Pengajuan',
                                style: AppTypography.cardTitle.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Tidak ditemukan surat izin yang cocok dengan "$_searchQuery".'
                                    : 'Tidak ditemukan surat izin berstatus $_activeTab.',
                                style: AppTypography.smallHint,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    if (widget.state.leavesError != null) ...[
                      DataErrorCard(
                        title: 'Gagal Memperbarui Data',
                        message: widget.state.leavesError!,
                        onRetry: () => widget.state.fetchHomeroomLeavesData(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleRequests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final req = visibleRequests[index];
                        final durationDays =
                            req.endDate.difference(req.startDate).inDays + 1;
                        final dateStr =
                            '${req.startDate.day} ${_getMonthName(req.startDate.month)} - ${req.endDate.day} ${_getMonthName(req.endDate.month)} ${req.startDate.year} ($durationDays Hari)';
                        final metaLabel = (req.className.isNotEmpty && req.className != '-')
                            ? '${req.className} • NISN. ${req.nisn}'
                            : 'NISN. ${req.nisn}';

                        return LeaveRequestCard(
                          studentName: req.studentName,
                          nisn: metaLabel,
                          leaveType: req.type.label,
                          dateRange: dateStr,
                          leaveTime: req.leaveTime,
                          reason: req.reason,
                          rejectionNote: req.rejectionNote,
                          status: req.status.label,
                          verifiedBy: req.verifiedBy.isNotEmpty ? req.verifiedBy : null,
                          onViewTap: () => widget.onSelectDetail(req),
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

  String _getMonthName(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return months[month];
  }
}

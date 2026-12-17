import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/scp_page_header.dart';

class IndustriStudentsScreen extends StatefulWidget {
  final AppState state;
  final ValueChanged<IndustryPlacement> onOpenAssessment;

  const IndustriStudentsScreen({
    super.key,
    required this.state,
    required this.onOpenAssessment,
  });

  @override
  State<IndustriStudentsScreen> createState() => _IndustriStudentsScreenState();
}

class _IndustriStudentsScreenState extends State<IndustriStudentsScreen> {
  String _selectedAssessmentFilter = 'all';
  int? _selectedDudiId;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPlacements();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPlacements() async {
    await widget.state.fetchIndustryPlacementsData(
      dudiId: _selectedDudiId,
      search: _searchController.text.trim(),
      assessmentStatus: _selectedAssessmentFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.state.currentUser;
    final placements = widget.state.industryPlacements;
    final dudis = widget.state.industryDudis;
    final dudiSubtitle = widget.state.primaryDudiName.isNotEmpty
        ? widget.state.primaryDudiName
        : 'Pembimbing Industri';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScpPageHeader(
            title: 'Siswa PKL & Raport',
            studentName: user.name,
            className: dudiSubtitle,
            showCycleBadge: false,
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryIndigo,
              onRefresh: _loadPlacements,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _loadPlacements(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama siswa atau NISN...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              tooltip: 'Bersihkan pencarian',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _loadPlacements();
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StudentFilterPill(
                          label: 'Semua',
                          selected: _selectedAssessmentFilter == 'all',
                          onTap: () {
                            setState(() => _selectedAssessmentFilter = 'all');
                            _loadPlacements();
                          },
                        ),
                        const SizedBox(width: 8),
                        _StudentFilterPill(
                          label: 'Belum Dinilai',
                          selected: _selectedAssessmentFilter == 'unassessed',
                          onTap: () {
                            setState(
                              () => _selectedAssessmentFilter = 'unassessed',
                            );
                            _loadPlacements();
                          },
                        ),
                        const SizedBox(width: 8),
                        _StudentFilterPill(
                          label: 'Sudah Dinilai',
                          selected: _selectedAssessmentFilter == 'assessed',
                          onTap: () {
                            setState(
                              () => _selectedAssessmentFilter = 'assessed',
                            );
                            _loadPlacements();
                          },
                        ),
                      ],
                    ),
                  ),

                  if (dudis.length > 1) ...[
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<int?>(
                      initialValue: _selectedDudiId,
                      decoration: const InputDecoration(
                        labelText: 'Filter Instansi / DUDI',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua DUDI Binaan'),
                        ),
                        ...dudis.map(
                          (d) => DropdownMenuItem<int?>(
                            value: d.id,
                            child: Text(
                              d.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedDudiId = value);
                        _loadPlacements();
                      },
                    ),
                  ],

                  const SizedBox(height: AppSpacing.lg),

                  if (widget.state.isLoadingIndustryPlacements)
                    const DataLoadingCard(
                      message: 'Memuat daftar siswa PKL binaan...',
                    )
                  else if (widget.state.industryPlacementsError != null)
                    DataErrorCard(
                      title: 'Gagal Memuat Data Siswa PKL',
                      message: widget.state.industryPlacementsError!,
                      onRetry: _loadPlacements,
                    )
                  else if (placements.isEmpty)
                    DataEmptyCard(
                      icon: Icons.people_outline_rounded,
                      title: 'Belum Ada Siswa PKL',
                      subtitle: _selectedAssessmentFilter == 'all'
                          ? 'Belum ada penempatan siswa PKL aktif pada DUDI yang Anda kelola.'
                          : 'Tidak ada siswa PKL yang cocok dengan filter penilaian saat ini.',
                      action: _selectedAssessmentFilter != 'all'
                          ? OutlinedButton(
                              onPressed: () {
                                setState(
                                  () => _selectedAssessmentFilter = 'all',
                                );
                                _loadPlacements();
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              child: const Text('Tampilkan Semua Siswa'),
                            )
                          : null,
                    )
                  else
                    ...placements.map((placement) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _PlacementStudentCard(
                          placement: placement,
                          showDudiName: dudis.length > 1,
                          onOpenAssessment: () =>
                              widget.onOpenAssessment(placement),
                        ),
                      );
                    }),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlacementStudentCard extends StatelessWidget {
  final IndustryPlacement placement;
  final bool showDudiName;
  final VoidCallback onOpenAssessment;

  const _PlacementStudentCard({
    required this.placement,
    required this.showDudiName,
    required this.onOpenAssessment,
  });

  @override
  Widget build(BuildContext context) {
    final assessment = placement.assessment;
    final initials = placement.studentName.trim().isNotEmpty
        ? placement.studentName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
            .join()
        : 'S';

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppSpacing.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.lightIndigoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: AppTypography.cardTitle.copyWith(
                    color: AppColors.primaryIndigo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      placement.studentName,
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${placement.classroomName} • NISN ${placement.studentIdentifier}',
                      style: AppTypography.caption,
                    ),
                    if (showDudiName) ...[
                      const SizedBox(height: 2),
                      Text(
                        placement.dudiName,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primaryIndigo,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (assessment != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: PklAssessmentModel.resolvePredicateBgColor(
                      assessment.predicate,
                    ),
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusSmall),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        assessment.finalScore.toStringAsFixed(1),
                        style: AppTypography.tabularFigure.copyWith(
                          fontSize: 15,
                          color: PklAssessmentModel.resolvePredicateColor(
                            assessment.predicate,
                          ),
                        ),
                      ),
                      Text(
                        assessment.predicate,
                        style: AppTypography.microBadge.copyWith(
                          fontSize: 10,
                          color: PklAssessmentModel.resolvePredicateColor(
                            assessment.predicate,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lavenderLight,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusSmall),
                  ),
                  child: Text(
                    'Belum Dinilai',
                    style: AppTypography.microBadge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Info Guru Pembimbing & Periode
          Row(
            children: [
              const Icon(
                Icons.school_outlined,
                size: 15,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Pembimbing Sekolah: ${placement.supervisorTeacherName}',
                  style: AppTypography.smallHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (placement.startDate != null && placement.endDate != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.date_range_outlined,
                  size: 15,
                  color: AppColors.textTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Periode: ${placement.startDate} s.d. ${placement.endDate}',
                  style: AppTypography.smallHint,
                ),
              ],
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // Rekap Jurnal Siswa
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MiniMetricChip(
                label: 'Hadir ${placement.hadirCount}',
                bg: AppColors.statusApprovedBg,
                fg: AppColors.statusApprovedText,
              ),
              _MiniMetricChip(
                label: 'Izin ${placement.izinCount}',
                bg: AppColors.alertBlueBg,
                fg: AppColors.primaryIndigo,
              ),
              _MiniMetricChip(
                label: 'Sakit ${placement.sakitCount}',
                bg: AppColors.statusPendingBg,
                fg: AppColors.statusPendingText,
              ),
              if (placement.pendingJournalsCount > 0)
                _MiniMetricChip(
                  label: '${placement.pendingJournalsCount} Menunggu',
                  bg: AppColors.statusRejectedBg,
                  fg: AppColors.statusRejectedText,
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.sm),

          SizedBox(
            width: double.infinity,
            child: assessment == null
                ? FilledButton.icon(
                    onPressed: onOpenAssessment,
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Input Nilai Raport PKL'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      backgroundColor: AppColors.primaryIndigo,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMedium),
                      ),
                    ),
                  )
                : OutlinedButton.icon(
                    onPressed: onOpenAssessment,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Lihat & Ubah Nilai Raport PKL'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      foregroundColor: AppColors.primaryIndigo,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMedium),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _MiniMetricChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypography.microBadge.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StudentFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StudentFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryIndigo : AppColors.white,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
          border: Border.all(
            color: selected ? AppColors.primaryIndigo : AppColors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.labelButton.copyWith(
            fontSize: 13,
            color: selected ? AppColors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

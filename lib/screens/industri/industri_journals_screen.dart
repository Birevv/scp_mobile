import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/cards/on_demand_photo_card.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/scp_page_header.dart';
import '../../widgets/navigation/list_pagination_bar.dart';

class IndustriJournalsScreen extends StatefulWidget {
  final AppState state;
  final PklJournal? initialSelectedJournal;
  final VoidCallback? onInitialJournalConsumed;

  const IndustriJournalsScreen({
    super.key,
    required this.state,
    this.initialSelectedJournal,
    this.onInitialJournalConsumed,
  });

  @override
  State<IndustriJournalsScreen> createState() => _IndustriJournalsScreenState();
}

class _IndustriJournalsScreenState extends State<IndustriJournalsScreen> {
  String _selectedValidation = 'pending';
  int? _selectedDudiId;
  final TextEditingController _searchController = TextEditingController();
  int _currentPage = 1;
  bool _isValidating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadJournals(page: 1);
      if (widget.initialSelectedJournal != null) {
        final target = widget.initialSelectedJournal!;
        widget.onInitialJournalConsumed?.call();
        _openDetailSheet(target);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadJournals({int page = 1}) async {
    _currentPage = page;
    await widget.state.fetchIndustryJournalsData(
      validationStatus: _selectedValidation,
      dudiId: _selectedDudiId,
      search: _searchController.text.trim(),
      page: page,
    );
  }

  Future<void> _handleValidate(
    PklJournal journal,
    String targetStatus, {
    BuildContext? sheetContext,
  }) async {
    final isApprove = targetStatus == 'approved';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isApprove ? 'Setujui Jurnal PKL?' : 'Minta Revisi Jurnal?',
          style: AppTypography.heading2,
        ),
        content: Text(
          isApprove
              ? 'Setelah disetujui, siswa (${journal.studentName ?? 'Siswa'}) tidak dapat mengubah jurnal tanggal ${journal.dateFormatted} ini lagi.'
              : 'Jurnal tanggal ${journal.dateFormatted} milik ${journal.studentName ?? 'Siswa'} akan ditandai perlu revisi.',
          style: AppTypography.bodyText,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor:
                  isApprove ? AppColors.statusHadir : AppColors.statusAlpa,
            ),
            child: Text(isApprove ? 'Setujui' : 'Minta Revisi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isValidating = true);
    final res = await widget.state.validateIndustryJournalOnServer(
      journalId: journal.id,
      validationStatus: targetStatus,
    );
    if (!mounted) return;
    setState(() => _isValidating = false);

    if (sheetContext != null && sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor:
            res.success ? AppColors.statusApprovedText : AppColors.statusAlpa,
      ),
    );

    if (res.success) {
      await _loadJournals(page: _currentPage);
    }
  }

  void _openDetailSheet(PklJournal journal) {
    final statusEnum = AttendanceStatus.fromString(journal.status);
    final validationMeta = _validationStyle(journal.validationStatus);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detail Jurnal PKL',
                                style: AppTypography.heading2,
                              ),
                              Text(
                                '${journal.studentName ?? 'Siswa'} • ${journal.classroomName ?? '-'}',
                                style: AppTypography.smallHint,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Tutup',
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              label: journal.dateFormatted,
                              bgColor: AppColors.lavenderLight,
                              textColor: AppColors.textPrimary,
                            ),
                            _InfoChip(
                              label: journal.workMode != null &&
                                      journal.workMode!.isNotEmpty
                                  ? '${journal.status} (${journal.workMode})'
                                  : journal.status,
                              bgColor: statusEnum.bgColor,
                              textColor: statusEnum.color,
                            ),
                            _InfoChip(
                              label: validationMeta.label,
                              bgColor: validationMeta.bgColor,
                              textColor: validationMeta.textColor,
                            ),
                          ],
                        ),
                        if (journal.workplaceName != null &&
                            journal.workplaceName!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Instansi / DUDI',
                            style: AppTypography.caption,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            journal.workplaceName!,
                            style: AppTypography.cardTitle,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Uraian Kegiatan',
                          style: AppTypography.cardTitle,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMedium),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            journal.activityDescription.isNotEmpty
                                ? journal.activityDescription
                                : '-',
                            style: AppTypography.bodyText,
                          ),
                        ),
                        if (journal.notes != null &&
                            journal.notes!.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text('Catatan Siswa', style: AppTypography.cardTitle),
                          const SizedBox(height: 6),
                          Text(journal.notes!, style: AppTypography.bodyText),
                        ],
                        if (journal.allPhotoUrls.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Bukti Foto Kegiatan (${journal.allPhotoUrls.length})',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: 8),
                          ...journal.allPhotoUrls.asMap().entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: OnDemandPhotoCard(
                                apiService: widget.state.apiService,
                                rawPhotoUrl: entry.value,
                                title:
                                    'Foto ${entry.key + 1} - ${journal.studentName ?? 'Siswa'}',
                              ),
                            );
                          }),
                        ],
                        if (journal.validatedByName != null &&
                            journal.validatedByName!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Divalidasi oleh: ${journal.validatedByName}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      16 + MediaQuery.paddingOf(sheetCtx).bottom,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Row(
                      children: [
                        if (journal.validationStatus != 'rejected')
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isValidating
                                  ? null
                                  : () => _handleValidate(
                                        journal,
                                        'rejected',
                                        sheetContext: sheetCtx,
                                      ),
                              icon: const Icon(Icons.edit_note_rounded, size: 18),
                              label: const Text('Minta Revisi'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                foregroundColor: AppColors.statusAlpa,
                                side: const BorderSide(
                                  color: AppColors.statusAlpa,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMedium,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (journal.validationStatus != 'rejected' &&
                            journal.validationStatus != 'approved')
                          const SizedBox(width: 12),
                        if (journal.validationStatus != 'approved')
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _isValidating
                                  ? null
                                  : () => _handleValidate(
                                        journal,
                                        'approved',
                                        sheetContext: sheetCtx,
                                      ),
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                              ),
                              label: const Text('Setujui Jurnal'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                backgroundColor: AppColors.statusHadir,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMedium,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  _ValidationBadgeStyle _validationStyle(String status) {
    return switch (status.toLowerCase()) {
      'approved' => const _ValidationBadgeStyle(
          label: 'Disetujui',
          bgColor: AppColors.statusApprovedBg,
          textColor: AppColors.statusApprovedText,
        ),
      'rejected' => const _ValidationBadgeStyle(
          label: 'Perlu Revisi',
          bgColor: AppColors.statusRejectedBg,
          textColor: AppColors.statusRejectedText,
        ),
      _ => const _ValidationBadgeStyle(
          label: 'Menunggu',
          bgColor: AppColors.statusPendingBg,
          textColor: AppColors.statusPendingText,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.state.currentUser;
    final journals = widget.state.industryJournals;
    final dudis = widget.state.industryDudis;
    final dudiSubtitle = widget.state.primaryDudiName.isNotEmpty
        ? widget.state.primaryDudiName
        : 'Pembimbing Industri';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScpPageHeader(
            title: 'Validasi Jurnal PKL',
            studentName: user.name,
            className: dudiSubtitle,
            showCycleBadge: false,
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryIndigo,
              onRefresh: () => _loadJournals(page: _currentPage),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // Search input
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _loadJournals(page: 1),
                    decoration: InputDecoration(
                      hintText: 'Cari nama siswa atau uraian kegiatan...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              tooltip: 'Bersihkan pencarian',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _loadJournals(page: 1);
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Validation status filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterPill(
                          label: 'Menunggu',
                          selected: _selectedValidation == 'pending',
                          onTap: () {
                            setState(() => _selectedValidation = 'pending');
                            _loadJournals(page: 1);
                          },
                        ),
                        const SizedBox(width: 8),
                        _FilterPill(
                          label: 'Semua',
                          selected: _selectedValidation == 'all',
                          onTap: () {
                            setState(() => _selectedValidation = 'all');
                            _loadJournals(page: 1);
                          },
                        ),
                        const SizedBox(width: 8),
                        _FilterPill(
                          label: 'Disetujui',
                          selected: _selectedValidation == 'approved',
                          onTap: () {
                            setState(() => _selectedValidation = 'approved');
                            _loadJournals(page: 1);
                          },
                        ),
                        const SizedBox(width: 8),
                        _FilterPill(
                          label: 'Perlu Revisi',
                          selected: _selectedValidation == 'rejected',
                          onTap: () {
                            setState(() => _selectedValidation = 'rejected');
                            _loadJournals(page: 1);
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
                        _loadJournals(page: 1);
                      },
                    ),
                  ],

                  const SizedBox(height: AppSpacing.lg),

                  if (widget.state.isLoadingIndustryJournals)
                    const DataLoadingCard(
                      message: 'Memuat daftar jurnal PKL...',
                    )
                  else if (widget.state.industryJournalsError != null)
                    DataErrorCard(
                      title: 'Gagal Memuat Jurnal PKL',
                      message: widget.state.industryJournalsError!,
                      onRetry: () => _loadJournals(page: _currentPage),
                    )
                  else if (journals.isEmpty)
                    DataEmptyCard(
                      icon: Icons.assignment_turned_in_outlined,
                      title: _selectedValidation == 'pending'
                          ? 'Tidak Ada Jurnal Menunggu'
                          : 'Belum Ada Data Jurnal',
                      subtitle: _selectedValidation == 'pending'
                          ? 'Semua jurnal siswa PKL pada filter ini telah divalidasi.'
                          : 'Coba ubah filter status validasi atau kata kunci pencarian.',
                      action: _selectedValidation != 'all'
                          ? OutlinedButton(
                              onPressed: () {
                                setState(() => _selectedValidation = 'all');
                                _loadJournals(page: 1);
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              child: const Text('Tampilkan Semua Jurnal'),
                            )
                          : null,
                    )
                  else ...[
                    ...journals.map((journal) {
                      final statusEnum =
                          AttendanceStatus.fromString(journal.status);
                      final valMeta =
                          _validationStyle(journal.validationStatus);
                      final isPending = journal.validationStatus == 'pending';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: SoftCard(
                          onTap: () => _openDetailSheet(journal),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          borderRadius: AppSpacing.radiusLarge,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          journal.studentName ?? 'Siswa PKL',
                                          style: AppTypography.cardTitle,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${journal.classroomName ?? '-'} • ${journal.dateFormatted}',
                                          style: AppTypography.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  _InfoChip(
                                    label: valMeta.label,
                                    bgColor: valMeta.bgColor,
                                    textColor: valMeta.textColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _InfoChip(
                                    label: journal.workMode != null &&
                                            journal.workMode!.isNotEmpty
                                        ? '${journal.status} • ${journal.workMode}'
                                        : journal.status,
                                    bgColor: statusEnum.bgColor,
                                    textColor: statusEnum.color,
                                  ),
                                  if (journal.allPhotoUrls.isNotEmpty)
                                    _InfoChip(
                                      label:
                                          '${journal.allPhotoUrls.length} Foto',
                                      bgColor: AppColors.lightBlueBg,
                                      textColor: AppColors.primaryBlue,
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
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (isPending) ...[
                                const SizedBox(height: AppSpacing.md),
                                const Divider(
                                  height: 1,
                                  color: AppColors.borderSubtle,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: _isValidating
                                            ? null
                                            : () => _handleValidate(
                                                  journal,
                                                  'rejected',
                                                ),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                          foregroundColor: AppColors.statusAlpa,
                                          side: const BorderSide(
                                            color: AppColors.alertRedBorder,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusSmall,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Minta Revisi'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: _isValidating
                                            ? null
                                            : () => _handleValidate(
                                                  journal,
                                                  'approved',
                                                ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                          backgroundColor:
                                              AppColors.statusHadir,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusSmall,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Setujui'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                    if (widget.state.industryJournalsLastPage > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: ListPaginationBar(
                          currentPage: widget.state.industryJournalsCurrentPage,
                          totalPages: widget.state.industryJournalsLastPage,
                          totalItems: widget.state.industryJournalsTotal,
                          isLoading: widget.state.isLoadingIndustryJournals,
                          onPageChanged: (page) => _loadJournals(page: page),
                        ),
                      ),
                  ],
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

class _ValidationBadgeStyle {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _ValidationBadgeStyle({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _InfoChip({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
      ),
      child: Text(
        label,
        style: AppTypography.microBadge.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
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

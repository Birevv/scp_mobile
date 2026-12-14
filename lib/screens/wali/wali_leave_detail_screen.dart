import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/headers/header_with_gradient.dart';
import '../../widgets/cards/on_demand_photo_card.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/buttons/primary_button.dart';

class WaliLeaveDetailScreen extends StatefulWidget {
  final AppState state;
  final LeaveRequest request;
  final VoidCallback onBack;
  final VoidCallback onCompleted;

  const WaliLeaveDetailScreen({
    super.key,
    required this.state,
    required this.request,
    required this.onBack,
    required this.onCompleted,
  });

  @override
  State<WaliLeaveDetailScreen> createState() => _WaliLeaveDetailScreenState();
}

class _WaliLeaveDetailScreenState extends State<WaliLeaveDetailScreen> {
  final _rejectReasonController = TextEditingController();
  bool _isProcessing = false;
  late LeaveRequest _currentRequest;
  bool _isLoadingDetail = false;

  @override
  void initState() {
    super.initState();
    _currentRequest = widget.request;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchFreshDetail();
    });
  }

  Future<void> _fetchFreshDetail() async {
    setState(() => _isLoadingDetail = true);
    final fresh = await widget.state.fetchHomeroomLeaveDetailData(widget.request.id);
    if (mounted) {
      setState(() {
        _isLoadingDetail = false;
        if (fresh != null) {
          _currentRequest = fresh;
        }
      });
    }
  }

  @override
  void dispose() {
    _rejectReasonController.dispose();
    super.dispose();
  }

  void _handleApprove() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Setujui Pengajuan Izin?'),
        content: Text(
          'Setelah disetujui, presensi ananda ${_currentRequest.studentName} akan otomatis tersinkronisasi sebagai "${_currentRequest.type.label}" di jurnal mengajar guru bersangkutan.',
          style: AppTypography.bodyText,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.successHadir,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _processDecision(true);
            },
            child: const Text('Ya, Setujui'),
          ),
        ],
      ),
    );
  }

  void _handleReject() {
    _rejectReasonController.clear();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Pengajuan Izin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alasan penolakan untuk diberikan kepada siswa & orang tua:',
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _rejectReasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Misal: Dokumen surat dokter tidak valid atau tanggal kadaluarsa.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorAlpa,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (_rejectReasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Harap tuliskan alasan penolakan!'),
                    backgroundColor: AppColors.errorAlpa,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              _processDecision(false, _rejectReasonController.text.trim());
            },
            child: const Text('Tolak Surat'),
          ),
        ],
      ),
    );
  }

  Future<void> _processDecision(bool isApproved, [String? rejectReason]) async {
    setState(() => _isProcessing = true);

    final res = await widget.state.verifyHomeroomLeave(
      id: _currentRequest.id,
      approve: isApproved,
      rejectionNote: rejectReason,
    );

    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isApproved
              ? 'Surat berhasil disetujui & otomatis tersinkron ke jurnal guru!'
              : 'Pengajuan izin telah ditolak.'),
          backgroundColor:
              isApproved ? AppColors.statusHadir : AppColors.statusAlpa,
        ),
      );
      widget.onCompleted();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppColors.statusAlpa,
        ),
      );
    }
  }

  Future<void> _copyPhone(String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nomor kontak disalin: $phone'),
        backgroundColor: AppColors.secondaryTeal,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final req = _currentRequest;
    final durationDays = req.endDate.difference(req.startDate).inDays + 1;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final cleanPhone = (req.studentPhone ?? '').trim();
    final hasValidPhone = cleanPhone.isNotEmpty && cleanPhone != '-';
    final hasAttachment =
        req.documentPath != null && req.documentPath!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: req.status == LeaveStatus.pending
          ? Container(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                top: 12,
                bottom: bottomInset > 0 ? bottomInset + 8 : 14,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 8,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppColors.errorAlpa,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(
                        Icons.cancel_outlined,
                        color: AppColors.errorAlpa,
                        size: 18,
                      ),
                      label: Text(
                        'Tolak',
                        style: AppTypography.labelButton.copyWith(
                          color: AppColors.errorAlpa,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: _handleReject,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: 'Setujui (Approve)',
                      icon: Icons.check_circle_outline_rounded,
                      backgroundColor: AppColors.successHadir,
                      isLoading: _isProcessing,
                      onPressed: _handleApprove,
                    ),
                  ),
                ],
              ),
            )
          : null,
      body: Column(
        children: [
          // Header with Gradient
          HeaderWithGradient(
            userName: 'Tinjau Surat Perizinan',
            userSubtitle: '${req.studentName} • ${req.className}',
            leading: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: widget.onBack,
            ),
          ),
          if (_isLoadingDetail) const LinearProgressIndicator(minHeight: 2),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Student Profile Card
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: AppColors.lightBlueBorder,
                              child: Text(
                                req.studentName.isNotEmpty ? req.studentName[0] : 'S',
                                style: AppTypography.sectionTitle.copyWith(
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(req.studentName, style: AppTypography.cardTitle),
                                  const SizedBox(height: 2),
                                  Text(
                                    'NISN. ${req.nisn} • ${req.className}',
                                    style: AppTypography.smallHint.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: req.status.bgColor,
                                      borderRadius:
                                          BorderRadius.circular(AppSpacing.radiusSmall),
                                    ),
                                    child: Text(
                                      req.status.label,
                                      style: AppTypography.microBadge.copyWith(
                                        color: req.status.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (hasValidPhone) ...[
                          const SizedBox(height: AppSpacing.md),
                          const Divider(height: 1, color: AppColors.border),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              const Icon(
                                Icons.phone_outlined,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Kontak: $cleanPhone',
                                  style: AppTypography.smallHint.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 44,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppColors.secondaryTeal),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 15,
                                    color: AppColors.secondaryTeal,
                                  ),
                                  label: Text(
                                    'Salin',
                                    style: AppTypography.microBadge.copyWith(
                                      color: AppColors.secondaryTeal,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () => _copyPhone(cleanPhone),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Detail Rentang Waktu
                  Text('Rincian Jadwal Izin', style: AppTypography.sectionTitle),
                  const SizedBox(height: AppSpacing.sm),
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text('Jenis Surat:', style: AppTypography.smallHint),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: req.type == LeaveType.sakit
                                    ? AppColors.alertAmberBg
                                    : AppColors.alertBlueBg,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                              ),
                              child: Text(
                                req.type.label,
                                style: AppTypography.microBadge.copyWith(
                                  color: req.type == LeaveType.sakit
                                      ? AppColors.warningSakit
                                      : AppColors.infoIzin,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Rentang Tanggal:', style: AppTypography.smallHint),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '${req.startDate.day}/${req.startDate.month}/${req.startDate.year} s/d ${req.endDate.day}/${req.endDate.month}/${req.endDate.year}',
                                style: AppTypography.smallHint.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                        if (req.leaveTime != null && req.leaveTime!.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Jam / Sesi Pergi:', style: AppTypography.smallHint),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${req.leaveTime} WIB',
                                  style: AppTypography.smallHint.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total Durasi:', style: AppTypography.smallHint),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '$durationDays Hari Pembelajaran',
                                style: AppTypography.smallHint.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryBlue,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Alasan Lengkap
                  Text('Alasan Tertulis dari Siswa / Wali Murid',
                      style: AppTypography.sectionTitle),
                  const SizedBox(height: AppSpacing.sm),
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        req.reason.isNotEmpty ? req.reason : '-',
                        style: AppTypography.bodyText,
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Lampiran Dokumen Asli (On-Demand)
                  Text('Bukti Lampiran Dokumen', style: AppTypography.sectionTitle),
                  const SizedBox(height: AppSpacing.sm),
                  if (hasAttachment)
                    OnDemandPhotoCard(
                      apiService: widget.state.apiService,
                      rawPhotoUrl: req.documentPath!,
                      title: 'Lampiran Izin - ${req.studentName}',
                    )
                  else
                    SoftCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.image_not_supported_outlined,
                            color: AppColors.textTertiary,
                            size: 22,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Tidak ada lampiran bukti foto pada pengajuan ini.',
                              style: AppTypography.smallHint,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: AppSpacing.xl),

                  if (req.status != LeaveStatus.pending) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: req.status.bgColor,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMedium),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Surat ini telah diproses dengan status: ${req.status.label}',
                            style: AppTypography.cardTitle.copyWith(color: req.status.color),
                            textAlign: TextAlign.center,
                          ),
                          if (req.verifiedBy.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Diverifikasi oleh: ${req.verifiedBy}',
                              style: AppTypography.smallHint.copyWith(
                                color: req.status.color,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          if (req.rejectionNote != null &&
                              req.rejectionNote!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Alasan ditolak: ${req.rejectionNote}',
                              style: AppTypography.smallHint.copyWith(
                                color: AppColors.statusRejectedText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

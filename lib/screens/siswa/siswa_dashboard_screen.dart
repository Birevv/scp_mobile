import 'dart:async';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../constants/app_spacing.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/headers/header_with_gradient.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/cards/today_info_card.dart';
import '../../widgets/cards/attendance_donut_card.dart';
import '../../widgets/cards/data_state_view.dart';
import '../../widgets/menu_grid.dart';

class SiswaDashboardScreen extends StatefulWidget {
  final AppState state;
  final ValueChanged<String> onNavigate;
  final DateTime Function()? clock;

  const SiswaDashboardScreen({
    super.key,
    required this.state,
    required this.onNavigate,
    this.clock,
  });

  @override
  State<SiswaDashboardScreen> createState() => _SiswaDashboardScreenState();
}

class _SiswaDashboardScreenState extends State<SiswaDashboardScreen> {
  late DateTime _now;
  Timer? _clockTimer;

  DateTime _resolveNow() => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _now = _resolveNow();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final latest = _resolveNow();
      if (latest.minute != _now.minute ||
          latest.hour != _now.hour ||
          latest.day != _now.day) {
        setState(() {
          _now = latest;
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final onNavigate = widget.onNavigate;
    final user = state.currentUser;
    final summary = state.studentSummary;
    final todaySchedules = state.todaySchedules;
    final pendingRequests = state.leaveRequests
        .where((r) => r.status == LeaveStatus.pending)
        .toList();
    final TeachingSchedule? ongoingSchedule = state.todayEvent.disableKbm
        ? null
        : todaySchedules.where((s) => s.isOngoingAt(_now)).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryIndigo,
        onRefresh: () async {
          await Future.wait([
            state.fetchStudentDashboardData(),
            state.fetchStudentLeavesData(),
            state.fetchStudentHistoryData(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. HEADER PERSONAL (Logo SCP, Greeting, Name, Avatar, Class, Putaran 1/2 Badge)
              HeaderWithGradient(
                isDashboard: true,
                greeting: 'Selamat datang,',
                userName: user.name,
                userSubtitle: 'Siswa • ${user.className}',
                avatarUrl: user.avatarUrl,
                badgeText: '${state.activeCycle.label} Aktif',
                onAvatarTap: () => onNavigate('profile'),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Error state if dashboard data failed to load
                    if (state.dashboardError != null) ...[
                      DataErrorCard(
                        title: 'Gagal Memuat Data Dashboard',
                        message: state.dashboardError!,
                        onRetry: () => state.fetchStudentDashboardData(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // 1B. BANNER PENGINGAT JURNAL PKL (HANYA MUNCUL SAAT PERIODE PKL AKTIF)
                    if (state.pklStatus.isActive &&
                        state.pklStatus.pendingDates.isNotEmpty) ...[
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        border: Border.all(
                          color: AppColors.statusWarning.withValues(alpha: 0.45),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.statusPendingBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.work_history_rounded,
                                    color: AppColors.statusWarning,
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
                                        'Pengingat Pengisian Jurnal PKL',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        state.pklStatus.deadlineLabel ??
                                            'Segera isi jurnal PKL sebelum batas waktu 1 hari berakhir.',
                                        style: AppTypography.smallHint.copyWith(
                                          color: AppColors.statusWarning,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    onNavigate('siswa_pkl_journal_input'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryIndigo,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                ),
                                label: const Text('Isi Jurnal PKL Sekarang'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // 2. CARD INFORMASI HARI INI
                    TodayInfoCard(
                      formattedDate: state.currentDateLabel,
                      todayEvent: state.todayEvent,
                      activeCycle: state.activeCycle,
                      calendarEvents: state.calendarEvents,
                      upcomingEvent: state.upcomingEvent,
                      pklStatus: state.pklStatus,
                      onTapCalendarStatus: () => onNavigate('academic_calendar'),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // 3. CARD RINGKASAN KEHADIRAN (Donut Chart + 4 Indikator)
                    if (state.isLoadingDashboard && !summary.hasData)
                      const DataLoadingCard(
                        message: 'Memuat ringkasan kehadiran siswa...',
                      )
                    else if (state.dashboardError != null && !summary.hasData)
                      DataErrorCard(
                        title: 'Gagal Memuat Ringkasan Kehadiran',
                        message: state.dashboardError!,
                        onRetry: () => state.fetchStudentDashboardData(),
                      )
                    else
                      AttendanceDonutCard(
                        title: 'Ringkasan Kehadiran',
                        subtitle: summary.hasData && summary.percentage != null
                            ? 'Persentase Kehadiran Semester Ini (${summary.percentage!.toStringAsFixed(1)}%)'
                            : 'Belum ada data presensi',
                        hadirCount: summary.hadir,
                        sakitCount: summary.sakit,
                        izinCount: summary.izin,
                        alpaCount: summary.alpa,
                        percentage: summary.percentage,
                        onTapDetail: () => onNavigate('siswa_history'),
                      ),

                    const SizedBox(height: AppSpacing.lg),

                    // 4. AKSES CEPAT (Grid Menu dengan Ikon Ilustratif)
                    MenuGrid(
                      sectionTitle: 'Akses Cepat',
                      items: [
                        if (state.pklStatus.isActive)
                          MenuItemData(
                            label: 'Jurnal PKL',
                            icon: Icons.work_outline_rounded,
                            iconColor: AppColors.secondaryTeal,
                            bgColor: AppColors.lightTealBg,
                            badge: state.pklStatus.pendingDates.isNotEmpty
                                ? '${state.pklStatus.pendingDates.length}'
                                : null,
                            onTap: () => onNavigate('siswa_pkl_journals'),
                          ),
                        MenuItemData(
                          label: 'Jadwal Pelajaran',
                          icon: Icons.calendar_month_rounded,
                          iconColor: AppColors.brandPrimary,
                          bgColor: AppColors.brandAccent,
                          onTap: () => onNavigate('siswa_schedule'),
                        ),
                        MenuItemData(
                          label: 'Ajukan Izin',
                          icon: Icons.note_add_rounded,
                          iconColor: AppColors.secondaryTeal,
                          bgColor: AppColors.lightTealBg,
                          onTap: () => onNavigate('siswa_leave_request'),
                        ),
                        MenuItemData(
                          label: 'Riwayat Presensi',
                          icon: Icons.fact_check_rounded,
                          iconColor: AppColors.brandPrimary,
                          bgColor: AppColors.brandAccent,
                          onTap: () => onNavigate('siswa_history'),
                        ),
                        MenuItemData(
                          label: 'Perizinan Saya',
                          icon: Icons.mark_email_read_rounded,
                          iconColor: AppColors.statusWarning,
                          bgColor: AppColors.statusPendingBg,
                          badge: pendingRequests.isNotEmpty
                              ? '${pendingRequests.length}'
                              : null,
                          onTap: () => onNavigate('siswa_leave_status'),
                        ),
                        MenuItemData(
                          label: 'Kalender',
                          icon: Icons.date_range_rounded,
                          iconColor: AppColors.brandNavy,
                          bgColor: AppColors.brandAccent,
                          onTap: () => onNavigate('academic_calendar'),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // 5. JADWAL HARI INI
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Jadwal Hari Ini',
                            style: AppTypography.sectionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          children: [
                            if (kDebugMode) ...[
                              InkWell(
                                onTap: () => state.triggerTestClassEndingNotification(
                                  context: context,
                                  onNavigateToSchedule: () => onNavigate('siswa_schedule'),
                                ),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.brandAccent,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.brandPrimary.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.notifications_active_rounded,
                                        size: 12,
                                        color: AppColors.brandPrimary,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Uji Notif',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.brandPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            TextButton(
                              onPressed: () => onNavigate('siswa_schedule'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Lihat Semua ›',
                                style: AppTypography.smallHint.copyWith(
                                  color: AppColors.primaryIndigo,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    if (ongoingSchedule != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightTealBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.secondaryTeal.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 16,
                              color: AppColors.secondaryTeal,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Jam aktif sekarang: ${ongoingSchedule.startTime} - ${ongoingSchedule.endTime} WIB (${ongoingSchedule.subjectName})',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.statusApprovedText,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    if (state.isLoadingDashboard && todaySchedules.isEmpty)
                      const DataLoadingCard(
                        message: 'Memuat jadwal hari ini...',
                      )
                    else if (state.isKbmDisabledToday)
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        border: Border.all(
                          color: AppColors.secondaryTeal.withValues(alpha: 0.35),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.work_outline_rounded,
                              color: AppColors.secondaryTeal,
                              size: 32,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Jadwal Pelajaran Hari Ini Dinonaktifkan (${state.kbmDisabledBadgeLabel ?? ((state.pklStatus.isPklToday || state.todayEvent.isPkl) ? 'Sedang PKL' : 'Non-KBM')})',
                              style: AppTypography.cardTitle,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (state.pklStatus.isPklToday || state.todayEvent.isPkl)
                                  ? (state.pklStatus.lastWorkplaceName != null &&
                                          state.pklStatus.lastWorkplaceName!
                                              .trim()
                                              .isNotEmpty
                                      ? 'KBM reguler di kelas digantikan dengan kegiatan PKL di ${state.pklStatus.lastWorkplaceName!.trim()}.'
                                      : 'KBM reguler di kelas digantikan dengan kegiatan PKL di tempat PKL masing-masing.')
                                  : '${state.kbmDisabledTitle ?? 'Agenda sekolah'} sedang berlangsung, sehingga KBM reguler di kelas dinonaktifkan.',
                              style: AppTypography.smallHint,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else if (todaySchedules.isEmpty)
                      SoftCard(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'Tidak ada jadwal pelajaran untuk hari ini.',
                              style: AppTypography.smallHint,
                            ),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: todaySchedules.take(3).length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final s = todaySchedules[index];
                          final bool isOngoing =
                              !state.todayEvent.disableKbm && s.isOngoingAt(_now);

                          return SoftCard(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            borderRadius: AppSpacing.radiusLarge,
                            border: isOngoing
                                ? Border.all(
                                    color: AppColors.secondaryTeal,
                                    width: 1.5,
                                  )
                                : null,
                            onTap: () => onNavigate('siswa_schedule'),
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
                                        color: isOngoing
                                            ? AppColors.lightTealBg
                                            : AppColors.lightIndigoBg,
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Icon(
                                        Icons.menu_book_rounded,
                                        color: isOngoing
                                            ? AppColors.secondaryTeal
                                            : AppColors.primaryIndigo,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  s.subjectName,
                                                  style: AppTypography.cardTitle
                                                      .copyWith(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (isOngoing) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors
                                                        .statusApprovedBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      AppSpacing.radiusPill,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 6,
                                                        height: 6,
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: AppColors
                                                              .statusHadir,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Sedang Berlangsung',
                                                        style: AppTypography
                                                            .microBadge
                                                            .copyWith(
                                                          color: AppColors
                                                              .statusApprovedText,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: 9.5,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            s.teacherName,
                                            style: AppTypography.smallHint
                                                .copyWith(
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        size: 14,
                                        color: AppColors.primaryIndigo,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${s.startTime} - ${s.endTime} WIB',
                                        style:
                                            AppTypography.microBadge.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Icon(
                                        Icons.meeting_room_outlined,
                                        size: 14,
                                        color: AppColors.secondaryTeal,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          s.roomName,
                                          style: AppTypography.microBadge
                                              .copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                    // 6. INFORMASI PENGAJUAN IZIN (Hanya jika ada pending)
                    if (pendingRequests.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Informasi Pengajuan Izin',
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        borderRadius: AppSpacing.radiusLarge,
                        color: AppColors.statusPendingBg.withValues(alpha: 0.55),
                        border: Border.all(
                          color: AppColors.statusSakit.withValues(alpha: 0.4),
                          width: 1,
                        ),
                        onTap: () => onNavigate('siswa_leave_status'),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.statusPendingBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.hourglass_top_rounded,
                                color: AppColors.statusSakit,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Pengajuan ${pendingRequests.first.type.label}',
                                          style:
                                              AppTypography.cardTitle.copyWith(
                                            fontSize: 14,
                                            color: AppColors.statusPendingText,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.statusPendingBg,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusPill,
                                          ),
                                          border: Border.all(
                                            color: AppColors.statusSakit
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Text(
                                          'Pending',
                                          style:
                                              AppTypography.microBadge.copyWith(
                                            color: AppColors.statusPendingText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    pendingRequests.first.reason,
                                    style: AppTypography.smallHint.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Lihat detail status verifikasi',
                                          style:
                                              AppTypography.microBadge.copyWith(
                                            color: AppColors.primaryIndigo,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 13,
                                        color: AppColors.primaryIndigo,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),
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

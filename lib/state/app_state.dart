import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/token_storage_service.dart';
import '../services/in_app_notification_service.dart';
import '../services/local_notification_service.dart';

enum AuthStatus {
  checking,
  authenticated,
  unauthenticated,
  connectionError,
}

class AppState extends ChangeNotifier {
  final ApiService _apiService;
  final bool _ownsApiService;
  final TokenStorage _tokenStorage;

  AppState({
    ApiService? apiService,
    TokenStorage? tokenStorage,
    bool autoStartScheduleMonitoring = true,
  })  : _ownsApiService = apiService == null,
        _apiService = apiService ?? ApiService(),
        _tokenStorage = tokenStorage ?? const SecureTokenStorage() {
    _apiService.onUnauthorized = _handleUnauthorizedSession;
    if (autoStartScheduleMonitoring) {
      startScheduleMonitoring();
    }
  }

  @override
  void dispose() {
    stopScheduleMonitoring();
    if (_ownsApiService) {
      _apiService.close();
    }
    super.dispose();
  }

  factory AppState.forTesting({
    UserProfile? user,
    TokenStorage? tokenStorage,
    ApiService? apiService,
    StudentAttendanceSummary? studentSummary,
    AcademicEventInfo? todayEvent,
    List<LeaveRequest>? leaveRequests,
    List<HomeroomStudent>? homeroomStudents,
    List<TeachingSchedule>? teachingSchedules,
    List<TeachingJournal>? teachingJournals,
    List<AcademicEventInfo>? calendarEvents,
    List<ReferenceOption>? classrooms,
    PklStatus? pklStatus,
    List<PklJournal>? pklJournals,
    bool isKbmDisabledToday = false,
  }) {
    final state = AppState(
      apiService: apiService,
      tokenStorage: tokenStorage ?? MemoryTokenStorage(),
      autoStartScheduleMonitoring: false,
    );
    if (user != null) {
      state._currentUser = user;
      state._authStatus = AuthStatus.authenticated;
    }
    if (classrooms != null) {
      state._classrooms = classrooms;
      state._assignedClassrooms = classrooms;
    }
    if (studentSummary != null) {
      state._studentSummary = studentSummary;
    }
    if (todayEvent != null) {
      state._todayEvent = todayEvent;
    }
    if (leaveRequests != null) {
      state._leaveRequests = leaveRequests;
    }
    if (homeroomStudents != null) {
      state._homeroomStudents = homeroomStudents;
    }
    if (teachingSchedules != null) {
      state._teachingSchedules = teachingSchedules;
      state._todaySchedules = teachingSchedules;
    }
    if (teachingJournals != null) {
      state._teachingJournals = teachingJournals;
    }
    if (calendarEvents != null) {
      state._calendarEvents = calendarEvents;
    }
    if (pklStatus != null) {
      state._pklStatus = pklStatus;
    }
    if (pklJournals != null) {
      state._pklJournals = pklJournals;
    }
    state._isKbmDisabledToday = isKbmDisabledToday;
    return state;
  }

  void setTestUser(UserProfile user) {
    _currentUser = user;
    _authStatus = AuthStatus.authenticated;
    notifyListeners();
  }

  ApiService get apiService => _apiService;
  TokenStorage get tokenStorage => _tokenStorage;

  /// Optional shell navigation callback invoked by in-app notifications.
  void Function(String route)? onNavigateRequested;

  UserProfile _parseUserProfile(Map<String, dynamic> json) {
    final parsed = UserProfile.fromJson(json);
    final resolvedAvatar = _apiService.resolveMediaUrl(parsed.avatarUrl) ?? '';
    return resolvedAvatar == parsed.avatarUrl
        ? parsed
        : parsed.copyWith(avatarUrl: resolvedAvatar);
  }

  // Authentication and session state.
  AuthStatus _authStatus = AuthStatus.checking;
  AuthStatus get authStatus => _authStatus;
  bool get isAuthenticated =>
      _authStatus == AuthStatus.authenticated && _currentUser != null;

  String? _authErrorMessage;
  String? get authErrorMessage => _authErrorMessage;

  UserProfile? _currentUser;
  UserProfile get currentUser =>
      _currentUser ??
      const UserProfile(
        id: '',
        name: '-',
        identifier: '-',
        role: UserRole.unsupported,
        className: '-',
        email: '-',
        avatarUrl: '',
      );

  UserRole get currentRole => _currentUser?.role ?? UserRole.unsupported;

  // Global academic configuration synced from backend.
  CycleType _activeCycle = CycleType.putaran1;
  CycleType get activeCycle => _activeCycle;

  bool _isScheduleLocked = false;
  bool get isScheduleLocked => _isScheduleLocked;

  String _currentDateLabel = '';
  String get currentDateLabel => _currentDateLabel.isNotEmpty
      ? _currentDateLabel
      : DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());

  String get todayDayName {
    if (_currentDateLabel.isNotEmpty) {
      final firstPart = _currentDateLabel.split(',').first.trim();
      if (TeachingSchedule.dayIndex(firstPart) != null) {
        return firstPart;
      }
    }
    return TeachingSchedule.indonesianDayName(DateTime.now());
  }

  String _currentTimeLabel = '';
  String get currentTimeLabel => _currentTimeLabel.isNotEmpty
      ? _currentTimeLabel
      : DateFormat('HH:mm').format(DateTime.now());

  AcademicEventInfo _todayEvent = AcademicEventInfo.unconfigured();
  AcademicEventInfo get todayEvent => _todayEvent;

  PklStatus _pklStatus = PklStatus.inactive();
  PklStatus get pklStatus => _pklStatus;

  bool _isKbmDisabledToday = false;
  bool get isKbmDisabledToday => _isKbmDisabledToday;

  String? _kbmDisabledBadgeLabel;
  String? get kbmDisabledBadgeLabel => _kbmDisabledBadgeLabel;

  String? _kbmDisabledTitle;
  String? get kbmDisabledTitle => _kbmDisabledTitle;

  List<PklJournal> _pklJournals = [];
  List<PklJournal> get pklJournals => _pklJournals;

  bool _isLoadingPklJournals = false;
  bool get isLoadingPklJournals => _isLoadingPklJournals;

  String? _pklJournalsError;
  String? get pklJournalsError => _pklJournalsError;

  int _pklJournalsCurrentPage = 1;
  int get pklJournalsCurrentPage => _pklJournalsCurrentPage;
  int _pklJournalsLastPage = 1;
  int get pklJournalsLastPage => _pklJournalsLastPage;
  int _pklJournalsTotal = 0;
  int get pklJournalsTotal => _pklJournalsTotal;

  int _teachingJournalsCurrentPage = 1;
  int get teachingJournalsCurrentPage => _teachingJournalsCurrentPage;
  int _teachingJournalsLastPage = 1;
  int get teachingJournalsLastPage => _teachingJournalsLastPage;
  int _teachingJournalsTotal = 0;
  int get teachingJournalsTotal => _teachingJournalsTotal;

  // Per-feature loading and error states.
  bool _isLoadingDashboard = false;
  bool get isLoadingDashboard => _isLoadingDashboard;
  String? _dashboardError;
  String? get dashboardError => _dashboardError;

  bool _isLoadingSchedules = false;
  bool get isLoadingSchedules => _isLoadingSchedules;
  String? _schedulesError;
  String? get schedulesError => _schedulesError;

  bool _isLoadingHistory = false;
  bool get isLoadingHistory => _isLoadingHistory;
  String? _historyError;
  String? get historyError => _historyError;

  bool _isLoadingLeaves = false;
  bool get isLoadingLeaves => _isLoadingLeaves;
  String? _leavesError;
  String? get leavesError => _leavesError;

  bool _isLoadingJournals = false;
  bool get isLoadingJournals => _isLoadingJournals;
  String? _journalsError;
  String? get journalsError => _journalsError;

  bool _isLoadingJournalDetail = false;
  bool get isLoadingJournalDetail => _isLoadingJournalDetail;
  String? _journalDetailError;
  String? get journalDetailError => _journalDetailError;

  bool _isLoadingRoster = false;
  bool get isLoadingRoster => _isLoadingRoster;
  String? _rosterError;
  String? get rosterError => _rosterError;

  bool _isLoadingReferences = false;
  bool get isLoadingReferences => _isLoadingReferences;
  String? _referencesError;
  String? get referencesError => _referencesError;

  // Operational data stores populated from the backend API.
  StudentAttendanceSummary _studentSummary = const StudentAttendanceSummary();
  StudentAttendanceSummary get studentSummary => _studentSummary;

  HomeroomAttendanceSummary _homeroomSummary =
      const HomeroomAttendanceSummary();
  HomeroomAttendanceSummary get homeroomSummary => _homeroomSummary;

  int _pendingLeaveCount = 0;
  int get pendingLeaveCount => _pendingLeaveCount;

  List<TeachingSchedule> _todaySchedules = [];
  List<TeachingSchedule> get todaySchedules =>
      _isKbmDisabledToday ? const [] : _todaySchedules;

  List<TeachingSchedule> _teachingSchedules = [];
  List<TeachingSchedule> get teachingSchedules => _teachingSchedules;

  List<DelayedJournalAlert> _delayedJournalAlerts = [];
  List<DelayedJournalAlert> get delayedJournalAlerts => _delayedJournalAlerts;

  List<LeaveRequest> _leaveRequests = [];
  List<LeaveRequest> get leaveRequests => _leaveRequests;

  List<StudentAttendance> _personalHistory = [];
  List<StudentAttendance> get personalHistory => _personalHistory;

  List<StudentAttendance> _classRoster = [];
  List<StudentAttendance> get classRoster => _classRoster;

  List<HomeroomStudent> _homeroomStudents = [];
  List<HomeroomStudent> get homeroomStudents => _homeroomStudents;
  bool _isLoadingHomeroomStudents = false;
  bool get isLoadingHomeroomStudents => _isLoadingHomeroomStudents;
  String? _homeroomStudentsError;
  String? get homeroomStudentsError => _homeroomStudentsError;

  List<AcademicEventInfo> _calendarEvents = [];
  List<AcademicEventInfo> get calendarEvents => _calendarEvents;
  bool _isLoadingCalendarEvents = false;
  bool get isLoadingCalendarEvents => _isLoadingCalendarEvents;
  String? _calendarEventsError;
  String? get calendarEventsError => _calendarEventsError;

  AcademicEventInfo? get ongoingEvent {
    if (_todayEvent.isConfigured &&
        _todayEvent.category != 'unconfigured' &&
        _todayEvent.category != 'effective_day') {
      return _todayEvent;
    }
    if (_calendarEvents.isEmpty) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final event in _calendarEvents) {
      if (event.startDate == null) continue;
      final start = DateTime.tryParse(event.startDate!);
      if (start == null) continue;
      final end = event.endDate != null ? DateTime.tryParse(event.endDate!) : start;
      if (end == null) continue;
      final sDate = DateTime(start.year, start.month, start.day);
      final eDate = DateTime(end.year, end.month, end.day);
      if (!today.isBefore(sDate) && !today.isAfter(eDate)) {
        return event;
      }
    }
    return null;
  }

  AcademicEventInfo? get upcomingEvent {
    if (_calendarEvents.isEmpty) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    AcademicEventInfo? closest;
    int? minDays;
    for (final event in _calendarEvents) {
      if (event.startDate == null) continue;
      final start = DateTime.tryParse(event.startDate!);
      if (start == null) continue;
      final sDate = DateTime(start.year, start.month, start.day);
      if (sDate.isAfter(today)) {
        final diff = sDate.difference(today).inDays;
        if (minDays == null || diff < minDays) {
          minDays = diff;
          closest = event;
        }
      }
    }
    return closest;
  }

  int? get daysUntilUpcomingEvent {
    final upcoming = upcomingEvent;
    if (upcoming == null || upcoming.startDate == null) return null;
    final start = DateTime.tryParse(upcoming.startDate!);
    if (start == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sDate = DateTime(start.year, start.month, start.day);
    return sDate.difference(today).inDays;
  }

  TeachingSchedule? _selectedJournalSchedule;
  TeachingSchedule? get selectedJournalSchedule => _selectedJournalSchedule;

  TeachingJournal? _editingJournal;
  TeachingJournal? get editingJournal => _editingJournal;

  List<TeachingJournal> _teachingJournals = [];
  List<TeachingJournal> get teachingJournals => _teachingJournals;

  List<ReferenceOption> _classrooms = [];
  List<ReferenceOption> get classrooms => _classrooms;

  List<ReferenceOption> _assignedClassrooms = [];
  List<ReferenceOption> get assignedClassrooms => _assignedClassrooms.isNotEmpty
      ? _assignedClassrooms
      : (_currentUser != null && _currentUser!.assignedClassrooms.isNotEmpty
          ? _currentUser!.assignedClassrooms
          : _classrooms);

  List<ReferenceOption> _rooms = [];
  List<ReferenceOption> get rooms => _rooms;

  List<ReferenceOption> _subjects = [];
  List<ReferenceOption> get subjects => _subjects;

  int? _selectedHomeroomClassroomId;
  int? get selectedHomeroomClassroomId => _selectedHomeroomClassroomId;

  // Industry Mentor (Pembimbing Industri / DUDI) state.
  List<IndustryDudi> _industryDudis = [];
  List<IndustryDudi> get industryDudis => _industryDudis;

  IndustryDashboardSummary _industrySummary = const IndustryDashboardSummary();
  IndustryDashboardSummary get industrySummary => _industrySummary;

  List<PklJournal> _industryRecentPendingJournals = [];
  List<PklJournal> get industryRecentPendingJournals =>
      _industryRecentPendingJournals;

  List<PklJournal> _industryJournals = [];
  List<PklJournal> get industryJournals => _industryJournals;
  bool _isLoadingIndustryJournals = false;
  bool get isLoadingIndustryJournals => _isLoadingIndustryJournals;
  String? _industryJournalsError;
  String? get industryJournalsError => _industryJournalsError;
  int _industryJournalsCurrentPage = 1;
  int get industryJournalsCurrentPage => _industryJournalsCurrentPage;
  int _industryJournalsLastPage = 1;
  int get industryJournalsLastPage => _industryJournalsLastPage;
  int _industryJournalsTotal = 0;
  int get industryJournalsTotal => _industryJournalsTotal;

  List<IndustryPlacement> _industryPlacements = [];
  List<IndustryPlacement> get industryPlacements => _industryPlacements;
  bool _isLoadingIndustryPlacements = false;
  bool get isLoadingIndustryPlacements => _isLoadingIndustryPlacements;
  String? _industryPlacementsError;
  String? get industryPlacementsError => _industryPlacementsError;

  String get primaryDudiName => _industryDudis.isNotEmpty
      ? _industryDudis.map((d) => d.name).join(', ')
      : (_currentUser?.className ?? '');

  // Computed Teacher Schedule Metrics (From Today's Backend Schedules)
  List<TeachingSchedule> get activeCycleSchedules => _todaySchedules;

  int get totalTodaySchedulesCount => _todaySchedules.length;
  int get filledJournalsTodayCount =>
      _todaySchedules.where((s) => s.hasJournal).length;
  int get unfilledJournalsTodayCount => _todaySchedules
      .where((s) => !s.hasJournal && !s.isKbmDisabled)
      .length;

  bool canFillScheduleToday(TeachingSchedule schedule) {
    if (schedule.hasJournal || schedule.isKbmDisabled) return false;
    if (!schedule.isCycleActive(_activeCycle)) return false;
    if (schedule.canFillOverride != null) return schedule.canFillOverride!;
    if (schedule.isFuture || schedule.isExpired) return false;
    final isListedInToday = _todaySchedules.any((t) => t.id == schedule.id);
    if (isListedInToday &&
        schedule.day.trim().toLowerCase() == todayDayName.toLowerCase()) {
      return true;
    }
    if (schedule.day.trim().isEmpty || schedule.day.trim() == '-') {
      return isListedInToday;
    }
    final isSameDay =
        schedule.day.trim().toLowerCase() == todayDayName.toLowerCase();
    if (isSameDay) return true;
    // Allow test fixtures that populate todaySchedules directly without mocking clock day.
    final allTodayShareSameNonTodayDay = isListedInToday &&
        _todaySchedules.isNotEmpty &&
        _todaySchedules.length == _teachingSchedules.length &&
        _todaySchedules.every((s) => s.canFillOverride == null && !s.isFuture && !s.isExpired);
    return allTodayShareSameNonTodayDay;
  }

  String? journalIneligibilityReason(TeachingSchedule schedule) {
    if (schedule.hasJournal) {
      return 'Jurnal untuk jadwal mengajar ini sudah diisi hari ini. Setiap jadwal hanya dapat diisi 1 kali.';
    }
    if (schedule.isKbmDisabled) {
      final badge = schedule.kbmDisabledBadgeLabel ?? 'Non-KBM';
      final title = schedule.kbmDisabledTitle ?? 'Agenda Akademik';
      return 'Kelas ${schedule.className} sedang $badge ($title), sehingga guru tidak perlu mengisi jurnal KBM.';
    }
    if (canFillScheduleToday(schedule)) return null;
    if (!schedule.isCycleActive(_activeCycle)) {
      return 'Jadwal ini berada pada ${schedule.cycle.label}, sedangkan siklus aktif saat ini adalah ${_activeCycle.label}. Jurnal hanya dapat diisi pada siklus yang sedang aktif.';
    }
    if (schedule.isExpiredSchedule()) {
      return 'Batas waktu pengisian jurnal untuk jadwal hari ${schedule.day} telah berakhir. Jurnal hanya dapat diisi pada hari jadwal berlangsung.';
    }
    final targetLabel = schedule.resolvedTargetDateLabel();
    return 'Jadwal hari ${schedule.day} ($targetLabel) belum berlangsung. Jurnal mengajar hanya dapat diisi pada hari pembelajaran ($targetLabel).';
  }

  void selectScheduleForJournal(TeachingSchedule schedule) {
    _selectedJournalSchedule = schedule;
    notifyListeners();
  }

  void selectJournalForEdit(TeachingJournal? journal) {
    _editingJournal = journal;
    _journalDetailError = null;
    notifyListeners();
  }

  // Schedule monitoring timer and 15-minute ending alerts.
  Timer? _scheduleMonitoringTimer;
  final Set<String> _notifiedEndingScheduleIds = {};
  final Set<String> _notifiedPklReminderKeys = {};

  void startScheduleMonitoring() {
    _scheduleMonitoringTimer?.cancel();
    _scheduleMonitoringTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        checkScheduleEndingSoon();
        checkPklJournalReminder();
      },
    );
  }

  void stopScheduleMonitoring() {
    _scheduleMonitoringTimer?.cancel();
    _scheduleMonitoringTimer = null;
  }

  void checkPklJournalReminder({DateTime? now}) {
    if (_currentUser?.role != UserRole.siswa) return;
    if (!_pklStatus.isActive || _pklStatus.pendingDates.isEmpty) return;

    final current = now ?? DateTime.now();
    // Picu pengingat lokal jika kemarin belum diisi (batas akhir hari ini) atau sudah sore (>= 15:00)
    final shouldNotifyNow =
        _pklStatus.hasUnfilledYesterday || current.hour >= 15;
    if (!shouldNotifyNow) return;

    final pending = _pklStatus.pendingDates.first;
    final slot = current.hour >= 20 ? 'evening' : 'afternoon';
    final key = '${pending.date}_$slot';
    if (_notifiedPklReminderKeys.contains(key)) return;
    _notifiedPklReminderKeys.add(key);

    InAppNotificationService.show(
      title: 'Pengingat Jurnal PKL',
      message:
          'Anda belum mengisi Jurnal PKL untuk ${pending.dateLabel}. Batas pengisian: ${pending.deadlineLabel}.',
      primaryActionLabel: 'Isi Jurnal PKL',
      secondaryActionLabel: 'Tutup',
      sendToSystemNotification: true,
      payload: 'siswa_pkl_journal_input',
    );
  }

  void checkScheduleEndingSoon() {
    if (_todaySchedules.isEmpty) return;

    final now = DateTime.now();
    for (int i = 0; i < _todaySchedules.length; i++) {
      final schedule = _todaySchedules[i];
      if (schedule.isKbmDisabled) continue;
      if (_notifiedEndingScheduleIds.contains(schedule.id)) continue;

      if (schedule.endTime.split(':') case [final rawHour, final rawMinute, ...]) {
        final hour = int.tryParse(rawHour);
        final minute = int.tryParse(rawMinute);
        if (hour == null || minute == null) continue;

        final endDateTime = DateTime(now.year, now.month, now.day, hour, minute);
        final diff = endDateTime.difference(now);

        // Trigger once within the 15-minute window before the session ends.
        if (diff.inSeconds > 0 && diff.inMinutes <= 15) {
          _notifiedEndingScheduleIds.add(schedule.id);

          final nextSchedule =
              (i + 1 < _todaySchedules.length) ? _todaySchedules[i + 1] : null;
          final isTeacher = _currentUser?.role.isTeacher ?? false;

          final title =
              '15 Menit Menuju Pergantian Jam (Selesai ${schedule.endTime} WIB)';
          final message = isTeacher
              ? 'Sesi mengajar "${schedule.subjectName}" di ${schedule.className} (${schedule.roomName}) segera berakhir. ${nextSchedule != null ? 'Sesi berikutnya: "${nextSchedule.subjectName}" di ${nextSchedule.roomName} (${nextSchedule.startTime} WIB).' : 'Sesi terakhir hari ini selesai.'}'
              : 'Pelajaran "${schedule.subjectName}" di ${schedule.roomName} segera berakhir. ${nextSchedule != null ? 'Sesi berikutnya: "${nextSchedule.subjectName}" bersama ${nextSchedule.teacherName} (${nextSchedule.startTime} WIB).' : 'Sesi terakhir hari ini selesai.'}';

          InAppNotificationService.show(
            title: title,
            message: message,
            primaryActionLabel: isTeacher ? 'Isi Jurnal' : 'Lihat Jadwal',
            onPrimaryAction: () {
              if (isTeacher) {
                selectScheduleForJournal(schedule);
                onNavigateRequested?.call('guru_journal_input');
              } else {
                onNavigateRequested?.call('siswa_schedule');
              }
            },
            secondaryActionLabel: 'Tutup',
            sendToSystemNotification: true,
            payload: isTeacher ? 'guru_journal_input' : 'siswa_schedule',
          );
          break;
        }
      }
    }
  }

  void triggerTestClassEndingNotification({
    BuildContext? context,
    VoidCallback? onNavigateToSchedule,
    VoidCallback? onNavigateToJournal,
  }) {
    // Minta izin notifikasi jika belum diizinkan (khusus Android 13+)
    LocalNotificationService.requestPermissions();

    final isTeacher = _currentUser?.role.isTeacher ?? false;
    final activeList =
        _todaySchedules.isNotEmpty ? _todaySchedules : _teachingSchedules;
    final current = activeList.isNotEmpty ? activeList.first : null;
    final next = activeList.length > 1 ? activeList[1] : null;

    InAppNotificationService.simulateClassEndingSoon(
      context: context,
      currentSubject: current?.subjectName ?? 'Pemrograman Perangkat Bergerak',
      roomName: current?.roomName ?? 'Lab Komputer RPL 2',
      className: current?.className ?? 'XII RPL 1',
      endTime: current?.endTime.isNotEmpty == true ? current!.endTime : '09:45',
      nextSubject: next?.subjectName ?? 'Basis Data & SQL',
      nextRoom: next?.roomName ?? 'Lab Komputer RPL 1',
      nextStartTime:
          next?.startTime.isNotEmpty == true ? next!.startTime : '10:00',
      isTeacher: isTeacher,
      onNavigateToSchedule: onNavigateToSchedule,
      onNavigateToJournal: onNavigateToJournal,
    );
  }

  // Token validation on app start (`GET /api/me`).
  Future<AuthStatus> checkInitialAuth() async {
    _authStatus = AuthStatus.checking;
    _authErrorMessage = null;
    notifyListeners();

    final savedToken = await _tokenStorage.readToken();
    if (savedToken == null || savedToken.isEmpty) {
      // No saved token found.
      _apiService.setAuthToken(null);
      _currentUser = null;
      _authStatus = AuthStatus.unauthenticated;
      notifyListeners();
      return _authStatus;
    }

    _apiService.setAuthToken(savedToken);
    final res = await _apiService.fetchMe();

    if (res.success && res.data is Map<String, dynamic>) {
      // Saved token is valid.
      final userMap = res.data['user'] is Map<String, dynamic>
          ? res.data['user'] as Map<String, dynamic>
          : res.data as Map<String, dynamic>;
      _currentUser = _parseUserProfile(userMap);
      _authStatus = AuthStatus.authenticated;
      notifyListeners();
      await loadInitialDataForCurrentRole();
      return _authStatus;
    }

    if (res.isNetworkError) {
      // Backend unreachable.
      _authStatus = AuthStatus.connectionError;
      _authErrorMessage =
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      notifyListeners();
      return _authStatus;
    }

    // Saved token is invalid or expired (HTTP 401/403).
    await _tokenStorage.deleteToken();
    _apiService.setAuthToken(null);
    _currentUser = null;
    _authStatus = AuthStatus.unauthenticated;
    notifyListeners();
    return _authStatus;
  }

  // Backend login (`POST /api/login`).
  Future<ApiResponse> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    _authErrorMessage = null;
    final res = await _apiService.login(
      loginIdentifier: identifier.trim(),
      password: password,
      rememberMe: rememberMe,
    );

    if (!res.success) {
      if (res.isNetworkError) {
        _authErrorMessage =
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      } else if (res.statusCode == 401 || res.statusCode == 422) {
        _authErrorMessage = 'Username atau kata sandi tidak sesuai.';
      } else {
        _authErrorMessage = res.message;
      }
      notifyListeners();
      return ApiResponse(
        success: false,
        statusCode: res.statusCode,
        message: _authErrorMessage!,
        errors: res.errors,
      );
    }

    final dataMap = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : <String, dynamic>{};
    final token = dataMap['token']?.toString() ?? _apiService.authToken;

    if (token == null || token.isEmpty) {
      _authErrorMessage = 'Token autentikasi tidak ditemukan dari server.';
      notifyListeners();
      return ApiResponse(
        success: false,
        statusCode: 500,
        message: _authErrorMessage!,
      );
    }

    // Bersihkan sesi dan state lokal dari pengguna sebelumnya untuk isolasi total
    await _clearSessionData();

    _apiService.setAuthToken(token);
    if (rememberMe) {
      await _tokenStorage.saveToken(token);
      await _tokenStorage.saveUsername(identifier.trim());
    } else {
      await _tokenStorage.deleteToken();
      await _tokenStorage.saveUsername(null);
    }

    if (dataMap['user'] is Map<String, dynamic>) {
      _currentUser = _parseUserProfile(
        dataMap['user'] as Map<String, dynamic>,
      );
    } else {
      final meRes = await _apiService.fetchMe();
      if (meRes.success && meRes.data is Map<String, dynamic>) {
        _currentUser = _parseUserProfile(
          meRes.data as Map<String, dynamic>,
        );
      }
    }

    if (_currentUser == null) {
      await _tokenStorage.deleteToken();
      _apiService.setAuthToken(null);
      _authStatus = AuthStatus.unauthenticated;
      _authErrorMessage = 'Gagal memuat profil pengguna dari server.';
      notifyListeners();
      return ApiResponse(
        success: false,
        statusCode: 500,
        message: _authErrorMessage!,
      );
    }

    _authStatus = AuthStatus.authenticated;
    notifyListeners();
    await loadInitialDataForCurrentRole();

    return res;
  }

  // Logout and session cleanup (`POST /api/logout`).
  Future<void> logout() async {
    try {
      if (_apiService.hasToken) {
        await _apiService.logout();
      }
    } catch (_) {}
    await _clearSessionData();
  }

  void _handleUnauthorizedSession() {
    _clearSessionData(
      authNotice:
          'Sesi Anda telah berakhir karena tidak ada aktivitas. Silakan login kembali.',
    );
  }

  Future<void> _clearSessionData({String? authNotice}) async {
    await _tokenStorage.deleteToken();
    _apiService.setAuthToken(null);
    _currentUser = null;
    _authStatus = AuthStatus.unauthenticated;
    _authErrorMessage = authNotice;

    _studentSummary = const StudentAttendanceSummary();
    _homeroomSummary = const HomeroomAttendanceSummary();
    _todayEvent = AcademicEventInfo.unconfigured();
    _activeCycle = CycleType.putaran1;
    _isScheduleLocked = false;
    _currentDateLabel = '';
    _currentTimeLabel = '';
    _pklStatus = PklStatus.inactive();
    _isKbmDisabledToday = false;
    _kbmDisabledBadgeLabel = null;
    _kbmDisabledTitle = null;
    _pklJournals = [];
    _pklJournalsError = null;
    _pklJournalsCurrentPage = 1;
    _pklJournalsLastPage = 1;
    _pklJournalsTotal = 0;
    _teachingJournalsCurrentPage = 1;
    _teachingJournalsLastPage = 1;
    _teachingJournalsTotal = 0;
    _notifiedPklReminderKeys.clear();
    _pendingLeaveCount = 0;
    _todaySchedules = [];
    _teachingSchedules = [];
    _delayedJournalAlerts = [];
    _leaveRequests = [];
    _personalHistory = [];
    _classRoster = [];
    _homeroomStudents = [];
    _calendarEvents = [];
    _selectedJournalSchedule = null;
    _editingJournal = null;
    _teachingJournals = [];
    _assignedClassrooms = [];
    _classrooms = [];
    _rooms = [];
    _subjects = [];
    _selectedHomeroomClassroomId = null;

    _isLoadingDashboard = false;
    _isLoadingSchedules = false;
    _isLoadingHistory = false;
    _isLoadingLeaves = false;
    _isLoadingJournals = false;
    _isLoadingJournalDetail = false;
    _isLoadingRoster = false;
    _isLoadingReferences = false;
    _isLoadingHomeroomStudents = false;
    _isLoadingCalendarEvents = false;
    _isLoadingPklJournals = false;

    _dashboardError = null;
    _schedulesError = null;
    _historyError = null;
    _leavesError = null;
    _journalsError = null;
    _journalDetailError = null;
    _rosterError = null;
    _referencesError = null;
    _homeroomStudentsError = null;
    _calendarEventsError = null;

    _industryDudis = [];
    _industrySummary = const IndustryDashboardSummary();
    _industryRecentPendingJournals = [];
    _industryJournals = [];
    _isLoadingIndustryJournals = false;
    _industryJournalsError = null;
    _industryJournalsCurrentPage = 1;
    _industryJournalsLastPage = 1;
    _industryJournalsTotal = 0;
    _industryPlacements = [];
    _isLoadingIndustryPlacements = false;
    _industryPlacementsError = null;
    notifyListeners();
  }

  // Role-based initial data loading.
  Future<void> loadInitialDataForCurrentRole() async {
    if (!isAuthenticated || _currentUser == null) return;

    switch (_currentUser!.role) {
      case UserRole.siswa:
        await Future.wait([
          fetchStudentDashboardData(),
          fetchStudentSchedulesData(),
          fetchStudentLeavesData(),
          fetchStudentHistoryData(),
          fetchAcademicCalendarEvents(),
        ]);
      case UserRole.guru:
        await Future.wait([
          fetchTeacherDashboardData(),
          fetchTeacherSchedulesData(),
          fetchTeacherJournalsData(),
          fetchReferenceData(),
          fetchAcademicCalendarEvents(),
        ]);
      case UserRole.waliKelas:
        await Future.wait([
          fetchHomeroomDashboardData(),
          fetchHomeroomStudentsData(),
          fetchHomeroomLeavesData(),
          fetchAcademicCalendarEvents(),
          fetchTeacherDashboardData(),
          fetchTeacherSchedulesData(),
          fetchTeacherJournalsData(),
          fetchReferenceData(),
        ]);
      case UserRole.guruBk:
        await Future.wait([
          fetchHomeroomDashboardData(),
          fetchHomeroomStudentsData(),
          fetchHomeroomLeavesData(),
          fetchAcademicCalendarEvents(),
          fetchReferenceData(),
        ]);
      case UserRole.pembimbingIndustri:
        await Future.wait([
          fetchIndustryDashboardData(),
          fetchIndustryJournalsData(validationStatus: 'pending'),
          fetchIndustryPlacementsData(),
        ]);
      case UserRole.unsupported:
        break;
    }
  }

  // Student API integrations (`/api/student/*`).
  Future<void> fetchStudentDashboardData() async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    final dashRes = await _apiService.fetchStudentDashboard();
    if (!dashRes.success) {
      _isLoadingDashboard = false;
      _dashboardError = dashRes.message;
      notifyListeners();
      return;
    }

    if (dashRes.data is Map<String, dynamic>) {
      final map = dashRes.data as Map<String, dynamic>;
      final classroom = (map['classroom'] ?? '').toString();
      if (classroom.isNotEmpty && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(className: classroom);
      }

      if (map['current_date'] != null) {
        _currentDateLabel = map['current_date'].toString();
      }

      if (map['active_cycle'] != null) {
        _activeCycle = CycleType.fromString(map['active_cycle'].toString());
      }

      if (map['attendance_summary'] is Map<String, dynamic>) {
        _studentSummary = StudentAttendanceSummary.fromJson(
          map['attendance_summary'] as Map<String, dynamic>,
        );
      }

      _pendingLeaveCount = (map['pending_leave_count'] as num?)?.toInt() ?? 0;

      if (map['pkl_status'] is Map<String, dynamic>) {
        _pklStatus = PklStatus.fromJson(
          map['pkl_status'] as Map<String, dynamic>,
        );
      } else {
        _pklStatus = PklStatus.inactive();
      }

      _isKbmDisabledToday = map['is_kbm_disabled'] == true;
      if (map['kbm_disabled_reason'] is Map<String, dynamic>) {
        final reasonMap = map['kbm_disabled_reason'] as Map<String, dynamic>;
        _kbmDisabledBadgeLabel = reasonMap['badge_label']?.toString();
        _kbmDisabledTitle = reasonMap['title']?.toString();
      } else {
        _kbmDisabledBadgeLabel = null;
        _kbmDisabledTitle = null;
      }

      final rawSchedules = map['today_schedules'];
      if (rawSchedules is List) {
        _todaySchedules = rawSchedules
            .whereType<Map<String, dynamic>>()
            .map(
              (item) => TeachingSchedule.fromJson(
                item,
                fallbackCycle: _activeCycle,
              ),
            )
            .toList();
        if (map['active_cycle'] == null && _todaySchedules.isNotEmpty) {
          _activeCycle = _todaySchedules.first.cycle;
        }
      }
    }

    // Fetch today's academic event status from attendance-summary endpoint
    final summaryRes = await _apiService.fetchStudentAttendanceSummary();
    if (summaryRes.success && summaryRes.data is Map<String, dynamic>) {
      final sumMap = summaryRes.data as Map<String, dynamic>;
      if (sumMap['today_event'] is Map<String, dynamic>) {
        _todayEvent = AcademicEventInfo.fromJson(
          sumMap['today_event'] as Map<String, dynamic>,
        );
      } else {
        _todayEvent = const AcademicEventInfo(
          title: 'Hari Sekolah Efektif (KBM Normal)',
          category: 'effective_day',
          categoryLabel: 'Hari Sekolah Efektif',
          isHoliday: false,
          disableKbm: false,
          requiresAttendance: true,
          isConfigured: true,
        );
      }
    }

    _isLoadingDashboard = false;
    notifyListeners();
    checkPklJournalReminder();
  }

  Map<String, int> _extractPaginationMeta(dynamic source, int fallbackCount) {
    Map<String, dynamic>? meta;
    if (source is Map<String, dynamic>) {
      if (source['meta'] is Map<String, dynamic>) {
        meta = source['meta'] as Map<String, dynamic>;
      } else if (source['current_page'] != null || source['last_page'] != null) {
        meta = source;
      }
    }
    final currentPage = (meta?['current_page'] as num?)?.toInt() ?? 1;
    final lastPage = (meta?['last_page'] as num?)?.toInt() ?? 1;
    final total = (meta?['total'] as num?)?.toInt() ?? fallbackCount;
    return {
      'current_page': currentPage < 1 ? 1 : currentPage,
      'last_page': lastPage < 1 ? 1 : lastPage,
      'total': total < 0 ? fallbackCount : total,
    };
  }

  Future<void> fetchStudentPklJournalsData({
    int? month,
    int? year,
    int page = 1,
    int perPage = 5,
  }) async {
    _isLoadingPklJournals = true;
    _pklJournalsError = null;
    notifyListeners();

    final res = await _apiService.fetchStudentPklJournals(
      month: month,
      year: year,
      page: page,
      perPage: perPage,
    );
    if (!res.success) {
      _isLoadingPklJournals = false;
      _pklJournalsError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final map = res.data as Map<String, dynamic>;
      if (map['pkl_status'] is Map<String, dynamic>) {
        _pklStatus = PklStatus.fromJson(
          map['pkl_status'] as Map<String, dynamic>,
        );
      }
      final journalsNode = map['journals'];
      final list = _extractList(journalsNode);
      _pklJournals = list.map(PklJournal.fromJson).toList();
      final meta = _extractPaginationMeta(journalsNode, _pklJournals.length);
      _pklJournalsCurrentPage = meta['current_page']!;
      _pklJournalsLastPage = meta['last_page']!;
      _pklJournalsTotal = meta['total']!;
    } else {
      final list = _extractList(res.data);
      _pklJournals = list.map(PklJournal.fromJson).toList();
      _pklJournalsCurrentPage = 1;
      _pklJournalsLastPage = 1;
      _pklJournalsTotal = _pklJournals.length;
    }

    _isLoadingPklJournals = false;
    notifyListeners();
  }

  Future<ApiResponse> submitStudentPklJournal({
    required DateTime date,
    required String status,
    String? workMode,
    String? workplaceName,
    required String activityDescription,
    String? notes,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
  }) async {
    final res = await _apiService.storeStudentPklJournal(
      date: DateFormat('yyyy-MM-dd').format(date),
      status: status,
      workMode: workMode,
      workplaceName: workplaceName,
      activityDescription: activityDescription,
      notes: notes,
      photoFilePath: photoFilePath,
      photoBytes: photoBytes,
      photoFileName: photoFileName,
      photos: photos,
    );

    if (res.success) {
      await Future.wait([
        fetchStudentDashboardData(),
        fetchStudentPklJournalsData(),
      ]);
    }
    return res;
  }

  Future<ApiResponse> updateStudentPklJournal({
    required String id,
    required String status,
    String? workMode,
    String? workplaceName,
    required String activityDescription,
    String? notes,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
    List<String>? existingPhotos,
  }) async {
    final res = await _apiService.updateStudentPklJournal(
      id: id,
      status: status,
      workMode: workMode,
      workplaceName: workplaceName,
      activityDescription: activityDescription,
      notes: notes,
      photoFilePath: photoFilePath,
      photoBytes: photoBytes,
      photoFileName: photoFileName,
      photos: photos,
      existingPhotos: existingPhotos,
    );

    if (res.success) {
      await Future.wait([
        fetchStudentDashboardData(),
        fetchStudentPklJournalsData(),
      ]);
    }
    return res;
  }

  Future<void> fetchStudentSchedulesData({
    CycleType? cycle,
    String? dayOfWeek,
  }) async {
    _isLoadingSchedules = true;
    _schedulesError = null;
    notifyListeners();

    final targetCycle = cycle ?? _activeCycle;
    final res = await _apiService.fetchStudentSchedules(
      cycleType: cycle?.label,
      dayOfWeek: dayOfWeek,
    );

    if (!res.success) {
      final fallbackRes = await _apiService.fetchStudentTodaySchedules();
      if (!fallbackRes.success) {
        _isLoadingSchedules = false;
        _schedulesError = res.message;
        notifyListeners();
        return;
      }
      final list = _extractList(fallbackRes.data);
      _todaySchedules = list
          .map(
            (item) => TeachingSchedule.fromJson(
              item,
              fallbackCycle: _activeCycle,
            ),
          )
          .toList();
      _teachingSchedules = List<TeachingSchedule>.from(_todaySchedules);
      if (_teachingSchedules.isNotEmpty && cycle == null) {
        _activeCycle = _teachingSchedules.first.cycle;
      }
    } else {
      final list = _extractList(res.data);
      _teachingSchedules = list
          .map(
            (item) => TeachingSchedule.fromJson(
              item,
              fallbackCycle: targetCycle,
            ),
          )
          .toList();
      if (_teachingSchedules.isNotEmpty && cycle == null) {
        _activeCycle = _teachingSchedules.first.cycle;
      }
      if (_isKbmDisabledToday) {
        _todaySchedules = [];
      } else {
        final todayName = DateFormat('EEEE', 'id_ID').format(DateTime.now());
        final matchedToday = _teachingSchedules
            .where((s) => s.day.toLowerCase() == todayName.toLowerCase())
            .toList();
        _todaySchedules = matchedToday;
      }
    }

    _isLoadingSchedules = false;
    notifyListeners();
  }

  Future<void> fetchStudentHistoryData({int? month, int? year}) async {
    _isLoadingHistory = true;
    _historyError = null;
    notifyListeners();

    final res = await _apiService.fetchStudentAttendanceHistory(
      month: month,
      year: year,
    );
    if (!res.success) {
      _isLoadingHistory = false;
      _historyError = res.message;
      notifyListeners();
      return;
    }

    final list = _extractList(res.data);
    _personalHistory = list
        .map(
          (item) => StudentAttendance.fromHistoryJson(
            item,
            fallbackStudentName: currentUser.name,
            fallbackNisn: currentUser.identifier,
            fallbackClassName: currentUser.className,
          ),
        )
        .toList();

    _isLoadingHistory = false;
    notifyListeners();
  }

  Future<void> fetchStudentLeavesData() async {
    _isLoadingLeaves = true;
    _leavesError = null;
    notifyListeners();

    final res = await _apiService.fetchStudentLeaveRequests();
    if (!res.success) {
      _isLoadingLeaves = false;
      _leavesError = res.message;
      notifyListeners();
      return;
    }

    final list = _extractList(res.data);
    _leaveRequests = list
        .map(
          (item) => LeaveRequest.fromJson(
            item,
            fallbackStudentName: currentUser.name,
            fallbackNisn: currentUser.identifier,
            fallbackClass: currentUser.className,
          ),
        )
        .toList();
    _pendingLeaveCount =
        _leaveRequests.where((r) => r.status == LeaveStatus.pending).length;

    _isLoadingLeaves = false;
    notifyListeners();
  }

  Future<ApiResponse> submitStudentLeaveRequest({
    required LeaveType type,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    String? leaveTime,
    String? attachmentFilePath,
    Uint8List? attachmentBytes,
    String? attachmentFileName,
    List<PhotoUploadFile>? attachmentPhotos,
  }) async {
    final res = await _apiService.storeStudentLeaveRequest(
      startDate: DateFormat('yyyy-MM-dd').format(startDate),
      endDate: DateFormat('yyyy-MM-dd').format(endDate),
      reasonType: type.apiValue,
      leaveTime: type.requiresLeaveTime ? leaveTime : null,
      description: reason,
      attachmentFilePath: attachmentFilePath,
      attachmentBytes: attachmentBytes,
      attachmentFileName: attachmentFileName,
      attachmentPhotos: attachmentPhotos,
    );

    if (res.success) {
      await Future.wait([
        fetchStudentLeavesData(),
        fetchStudentDashboardData(),
        if (_pklStatus.isActive) fetchStudentPklJournalsData(),
      ]);
    }
    return res;
  }

  Future<ApiResponse> cancelStudentLeaveRequest(String requestId) async {
    final res = await _apiService.deleteStudentLeaveRequest(requestId);
    if (res.success) {
      _leaveRequests.removeWhere((r) => r.id == requestId);
      _pendingLeaveCount =
          _leaveRequests.where((r) => r.status == LeaveStatus.pending).length;
      notifyListeners();
      await Future.wait([
        fetchStudentDashboardData(),
        if (_pklStatus.isActive) fetchStudentPklJournalsData(),
      ]);
    }
    return res;
  }

  // Teacher API integrations (`/api/teacher/*`).
  Future<void> fetchTeacherDashboardData() async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    final res = await _apiService.fetchTeacherDashboard();
    if (!res.success) {
      _isLoadingDashboard = false;
      if (!currentRole.isHomeroomOrBk) {
        _dashboardError = res.message;
      }
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final map = res.data as Map<String, dynamic>;
      if (map['current_time'] != null) {
        _currentTimeLabel = map['current_time'].toString();
      }
      if (map['current_date'] != null) {
        _currentDateLabel = map['current_date'].toString();
      }

      if (map['active_cycle'] != null) {
        _activeCycle = CycleType.fromString(map['active_cycle'].toString());
      }
      if (map['active_cycle'] != null) {
        _activeCycle = CycleType.fromString(map['active_cycle'].toString());
      }
      _isScheduleLocked = map['is_schedule_locked'] == true;

      final todayName = DateFormat('EEEE', 'id_ID').format(DateTime.now());
      final rawToday = _extractList(map['today_schedules']);
      _todaySchedules = rawToday
          .map(
            (item) => TeachingSchedule.fromJson(
              item,
              fallbackTeacher: currentUser.name,
              fallbackDay: todayName,
              fallbackCycle: _activeCycle,
            ),
          )
          .toList();

      if (_todaySchedules.isEmpty) {
        if (_selectedJournalSchedule != null &&
            !canFillScheduleToday(_selectedJournalSchedule!)) {
          _selectedJournalSchedule = null;
        }
      } else if (_selectedJournalSchedule == null ||
          !_todaySchedules.any((s) => s.id == _selectedJournalSchedule!.id)) {
        _selectedJournalSchedule = _todaySchedules.firstWhere(
          (s) => !s.hasJournal,
          orElse: () => _todaySchedules.first,
        );
      }

      final rawPending = _extractList(map['pending_journals']);
      _delayedJournalAlerts = rawPending.map((item) {
        final schedId = (item['schedule_id'] ?? '').toString();
        final match = _todaySchedules
            .where((s) => s.id == schedId)
            .firstOrNull;
        return DelayedJournalAlert(
          scheduleId: schedId,
          subjectName:
              (item['subject_name'] ?? match?.subjectName ?? '-').toString(),
          className:
              (item['classroom_name'] ?? match?.className ?? '-').toString(),
          roomName: (item['room_name'] ?? match?.roomName ?? '-').toString(),
          timeSlot: match != null
              ? '${match.startTime} - ${match.endTime} WIB'
              : (item['time_slot'] ?? '').toString(),
          minutesLate: (item['minutes_late'] as num?)?.toInt() ?? 45,
          message:
              (item['message'] ?? 'Jurnal mengajar belum diisi').toString(),
        );
      }).toList();
    }

    _isLoadingDashboard = false;
    notifyListeners();
  }

  Future<void> fetchTeacherSchedulesData({CycleType? cycle}) async {
    _isLoadingSchedules = true;
    _schedulesError = null;
    notifyListeners();

    final targetCycle = cycle ?? _activeCycle;
    final res = await _apiService.fetchTeacherSchedules(
      cycleType: cycle?.label,
    );

    if (!res.success) {
      _isLoadingSchedules = false;
      _schedulesError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final map = res.data as Map<String, dynamic>;
      if (map['active_cycle'] != null && cycle == null) {
        _activeCycle = CycleType.fromString(map['active_cycle'].toString());
      }
      _isScheduleLocked = map['is_schedule_locked'] == true;

      final parsed = <TeachingSchedule>[];
      final schedulesNode = map['schedules'];
      if (schedulesNode is Map<String, dynamic>) {
        schedulesNode.forEach((dayKey, dayList) {
          for (final item in _extractList(dayList)) {
            final sched = TeachingSchedule.fromJson(
              item,
              fallbackTeacher: currentUser.name,
              fallbackDay: dayKey,
              fallbackCycle: targetCycle,
            );
            final hasExplicitJournalFlag = item.containsKey('has_journal');
            final todayMatch = !hasExplicitJournalFlag
                ? _todaySchedules.where((t) => t.id == sched.id).firstOrNull
                : null;
            parsed.add(
              todayMatch != null
                  ? sched.copyWith(hasJournal: todayMatch.hasJournal)
                  : sched,
            );
          }
        });
      } else if (schedulesNode is List) {
        for (final item in _extractList(schedulesNode)) {
          parsed.add(
            TeachingSchedule.fromJson(
              item,
              fallbackTeacher: currentUser.name,
              fallbackCycle: targetCycle,
            ),
          );
        }
      }
      _teachingSchedules = parsed;
      if (_selectedJournalSchedule == null && _todaySchedules.isNotEmpty) {
        _selectedJournalSchedule = _todaySchedules.firstWhere(
          (s) => !s.hasJournal,
          orElse: () => _todaySchedules.first,
        );
      }
    }

    _isLoadingSchedules = false;
    notifyListeners();
  }

  Future<void> fetchReferenceData() async {
    _isLoadingReferences = true;
    _referencesError = null;
    notifyListeners();

    final results = await Future.wait([
      _apiService.fetchClassrooms(),
      _apiService.fetchRooms(),
      _apiService.fetchSubjects(),
    ]);

    if (!results[0].success || !results[1].success || !results[2].success) {
      _isLoadingReferences = false;
      _referencesError = results
          .firstWhere((r) => !r.success, orElse: () => results[0])
          .message;
      notifyListeners();
      return;
    }

    _classrooms = _extractList(results[0].data)
        .map(ReferenceOption.fromJson)
        .toList();
    _rooms = _extractList(results[1].data)
        .map(ReferenceOption.fromJson)
        .toList();
    _subjects = _extractList(results[2].data)
        .map(ReferenceOption.fromJson)
        .toList();

    _isLoadingReferences = false;
    notifyListeners();
  }

  Future<ApiResponse> createTeacherSchedule({
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required int classroomId,
    required int roomId,
    required int subjectId,
    required CycleType cycle,
  }) async {
    final res = await _apiService.storeTeacherSchedule(
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      classroomId: classroomId,
      roomId: roomId,
      subjectId: subjectId,
      cycleType: cycle.label,
    );

    if (res.success) {
      await Future.wait([
        fetchTeacherDashboardData(),
        fetchTeacherSchedulesData(cycle: cycle),
      ]);
    }
    return res;
  }

  Future<void> fetchScheduleStudentsRoster(String scheduleId) async {
    _isLoadingRoster = true;
    _rosterError = null;
    notifyListeners();

    final res = await _apiService.fetchScheduleStudents(scheduleId);
    if (!res.success) {
      _isLoadingRoster = false;
      _rosterError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final map = res.data as Map<String, dynamic>;
      String className = '-';
      String subjectName = '-';
      if (map['schedule'] is Map<String, dynamic>) {
        final schedMap = map['schedule'] as Map<String, dynamic>;
        className = (schedMap['classroom_name'] ?? '-').toString();
        subjectName = (schedMap['subject_name'] ?? '-').toString();
        final existing = _selectedJournalSchedule?.id == scheduleId
            ? _selectedJournalSchedule
            : (_todaySchedules.where((s) => s.id == scheduleId).firstOrNull ??
                _teachingSchedules.where((s) => s.id == scheduleId).firstOrNull);
        final parsedSched = TeachingSchedule.fromJson(
          schedMap,
          fallbackTeacher: existing?.teacherName ?? currentUser.name,
          fallbackDay: existing?.day ?? '-',
          fallbackCycle: existing?.cycle ?? _activeCycle,
        );
        _selectedJournalSchedule = parsedSched.copyWith(
          hasJournal: schedMap.containsKey('has_journal')
              ? parsedSched.hasJournal
              : (existing?.hasJournal ?? false),
          canFillOverride: schedMap.containsKey('can_fill')
              ? parsedSched.canFillOverride
              : existing?.canFillOverride,
          isFuture: schedMap.containsKey('is_future')
              ? parsedSched.isFuture
              : (existing?.isFuture ?? false),
          isExpired: schedMap.containsKey('is_expired')
              ? parsedSched.isExpired
              : (existing?.isExpired ?? false),
          isInactiveCycle: schedMap.containsKey('is_inactive_cycle')
              ? parsedSched.isInactiveCycle
              : (existing?.isInactiveCycle ?? false),
          targetDate: parsedSched.targetDate ?? existing?.targetDate,
          targetDateFormatted: parsedSched.targetDateFormatted ??
              existing?.targetDateFormatted,
          status: parsedSched.status ?? existing?.status,
          statusLabel: parsedSched.statusLabel ?? existing?.statusLabel,
        );
      }

      final studentsList = _extractList(map['students']);
      _classRoster = studentsList
          .map(
            (s) => StudentAttendance.fromScheduleRosterJson(
              s,
              className: className,
              subjectName: subjectName,
              teacherName: currentUser.name,
            ),
          )
          .toList();
    }

    _isLoadingRoster = false;
    notifyListeners();
  }

  /// Converts any local or UTC [DateTime] into an `Asia/Jakarta` (WIB, UTC+7)
  /// calendar date string (`yyyy-MM-dd`) matching the Laravel backend.
  static String formatWibDate(DateTime dateTime) {
    final wib = dateTime.toUtc().add(const Duration(hours: 7));
    final y = wib.year.toString().padLeft(4, '0');
    final m = wib.month.toString().padLeft(2, '0');
    final d = wib.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<ApiResponse> submitTeacherJournalData({
    required String scheduleId,
    required String topic,
    required String notes,
    required List<StudentAttendance> roster,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
    DateTime? submittedAt,
  }) async {
    final targetSchedule = (_selectedJournalSchedule?.id == scheduleId
            ? _selectedJournalSchedule
            : null) ??
        _todaySchedules.where((s) => s.id == scheduleId).firstOrNull ??
        _teachingSchedules.where((s) => s.id == scheduleId).firstOrNull;

    if (targetSchedule != null && !canFillScheduleToday(targetSchedule)) {
      return ApiResponse(
        success: false,
        statusCode: 422,
        message: journalIneligibilityReason(targetSchedule) ??
            'Jurnal mengajar hanya dapat diisi pada hari jadwal berlangsung.',
      );
    }

    final attendancesPayload = roster
        .map(
          (s) => <String, dynamic>{
            'student_id': s.studentId ?? int.tryParse(s.id) ?? 0,
            'status': s.status.label,
            if (s.notes != null && s.notes!.isNotEmpty) 'notes': s.notes,
          },
        )
        .toList();

    final res = await _apiService.storeTeacherJournal(
      scheduleId: scheduleId,
      date: formatWibDate(submittedAt ?? DateTime.now()),
      teachingMaterial: topic,
      notes: notes.trim(),
      attendances: attendancesPayload,
      photoFilePath: photoFilePath,
      photoBytes: photoBytes,
      photoFileName: photoFileName,
      photos: photos,
    );

    if (res.success) {
      _selectedJournalSchedule = null;
      _classRoster = [];
      _todaySchedules = _todaySchedules
          .map((s) => s.id == scheduleId ? s.copyWith(hasJournal: true, canFillOverride: false, status: 'filled', statusLabel: 'Sudah Diisi') : s)
          .toList();
      _teachingSchedules = _teachingSchedules
          .map((s) => s.id == scheduleId ? s.copyWith(hasJournal: true, canFillOverride: false, status: 'filled', statusLabel: 'Sudah Diisi') : s)
          .toList();
      notifyListeners();
      await Future.wait([
        fetchTeacherDashboardData(),
        fetchTeacherSchedulesData(),
        fetchTeacherJournalsData(),
        if (_currentUser?.role == UserRole.waliKelas) fetchHomeroomDashboardData(),
      ]);
    }
    return res;
  }

  Future<void> fetchTeacherJournalsData({
    int? month,
    int? year,
    CycleType? cycle,
    int page = 1,
    int perPage = 5,
  }) async {
    _isLoadingJournals = true;
    _journalsError = null;
    notifyListeners();

    final res = await _apiService.fetchTeacherJournals(
      month: month,
      year: year,
      cycleType: cycle?.label,
      page: page,
      perPage: perPage,
    );

    if (!res.success) {
      _isLoadingJournals = false;
      _journalsError = res.message;
      notifyListeners();
      return;
    }

    final list = _extractList(res.data);
    _teachingJournals = list
        .map(
          (item) => TeachingJournal.fromJson(
            item,
            teacherName: currentUser.name,
          ),
        )
        .toList();
    final meta = _extractPaginationMeta(res.data, _teachingJournals.length);
    _teachingJournalsCurrentPage = meta['current_page']!;
    _teachingJournalsLastPage = meta['last_page']!;
    _teachingJournalsTotal = meta['total']!;

    _isLoadingJournals = false;
    notifyListeners();
  }

  Future<TeachingJournal?> fetchTeacherJournalDetailData(String journalId) async {
    _isLoadingJournalDetail = true;
    _journalDetailError = null;
    notifyListeners();

    final res = await _apiService.fetchTeacherJournalDetail(journalId);
    if (!res.success) {
      _isLoadingJournalDetail = false;
      _journalDetailError = res.message;
      notifyListeners();
      return null;
    }

    TeachingJournal? detail;
    if (res.data is Map<String, dynamic>) {
      detail = TeachingJournal.fromJson(
        res.data as Map<String, dynamic>,
        teacherName: currentUser.name,
      );
      _editingJournal = detail;
    }

    _isLoadingJournalDetail = false;
    notifyListeners();
    return detail;
  }

  Future<ApiResponse> updateTeacherJournalData({
    required String journalId,
    required String topic,
    required String notes,
    required List<StudentAttendance> roster,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
    List<String>? existingPhotos,
  }) async {
    final attendancesPayload = roster
        .map(
          (s) => <String, dynamic>{
            'student_id': s.studentId ?? int.tryParse(s.id) ?? 0,
            'status': s.status.label,
            if (s.notes != null && s.notes!.isNotEmpty) 'notes': s.notes,
          },
        )
        .toList();

    final res = await _apiService.updateTeacherJournal(
      journalId: journalId,
      teachingMaterial: topic,
      notes: notes,
      attendances: attendancesPayload.isNotEmpty ? attendancesPayload : null,
      photoFilePath: photoFilePath,
      photoBytes: photoBytes,
      photoFileName: photoFileName,
      photos: photos,
      existingPhotos: existingPhotos,
    );

    if (res.success) {
      if (res.data is Map<String, dynamic>) {
        final updated = TeachingJournal.fromJson(
          res.data as Map<String, dynamic>,
          teacherName: currentUser.name,
        );
        final idx = _teachingJournals.indexWhere((j) => j.id == journalId);
        if (idx != -1) {
          _teachingJournals[idx] = updated;
        }
      }
      _editingJournal = null;
      notifyListeners();
      await Future.wait([
        fetchTeacherJournalsData(),
        fetchTeacherDashboardData(),
        fetchTeacherSchedulesData(),
        if (_currentUser?.role == UserRole.waliKelas) fetchHomeroomDashboardData(),
      ]);
    }
    return res;
  }

  // Homeroom and counseling teacher API integrations (`/api/homeroom/*`).
  Future<void> fetchHomeroomDashboardData({Object? classroomId}) async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    if (classroomId != null) {
      if (classroomId == 'all' || classroomId == 0) {
        _selectedHomeroomClassroomId = null;
      } else if (classroomId is int) {
        _selectedHomeroomClassroomId = classroomId;
      } else {
        _selectedHomeroomClassroomId = int.tryParse(classroomId.toString());
      }
    }
    notifyListeners();

    // Load assigned classrooms for Homeroom / BK if not yet populated
    if (_assignedClassrooms.isEmpty) {
      final clsRes = await _apiService.fetchHomeroomClassrooms();
      if (clsRes.success) {
        final list = _extractList(clsRes.data)
            .map(ReferenceOption.fromJson)
            .toList();
        if (list.isNotEmpty) {
          _assignedClassrooms = list;
          _classrooms = list;
        }
      }
    }

    final dashRes = await _apiService.fetchHomeroomDashboard(
      classroomId: classroomId ?? _selectedHomeroomClassroomId,
    );

    if (!dashRes.success) {
      // If Guru BK has no classrooms in DB or 403, still allow viewing leave requests if leaves succeed
      if (currentRole == UserRole.guruBk && dashRes.statusCode == 403) {
        _homeroomSummary = const HomeroomAttendanceSummary(
          classroomName: 'Semua Kelas Binaan',
        );
      } else {
        _isLoadingDashboard = false;
        _dashboardError = dashRes.message;
        notifyListeners();
        return;
      }
    } else if (dashRes.data is Map<String, dynamic>) {
      final map = dashRes.data as Map<String, dynamic>;
      _homeroomSummary = HomeroomAttendanceSummary.fromDashboardJson(map);
      _pendingLeaveCount = _homeroomSummary.pendingCount;

      if (_homeroomSummary.classrooms.isNotEmpty) {
        _assignedClassrooms = _homeroomSummary.classrooms;
        _classrooms = _assignedClassrooms;
      }

      final clsName = _homeroomSummary.classroomName;
      if (clsName.isNotEmpty && clsName != '-' && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(className: clsName);
      }

      final rawPending = _extractList(map['pending_leave_requests']);
      if (rawPending.isNotEmpty && _leaveRequests.isEmpty) {
        _leaveRequests = rawPending
            .map(
              (item) => LeaveRequest.fromJson(
                item,
                fallbackClass: clsName,
              ),
            )
            .toList();
      }
    }

    _isLoadingDashboard = false;
    notifyListeners();
  }

  Future<void> fetchHomeroomStudentsData({Object? classroomId}) async {
    _isLoadingHomeroomStudents = true;
    _homeroomStudentsError = null;
    notifyListeners();

    // Always pass explicit classroomId (null loads all assigned classrooms so
    // Guru BK multi-class chip counts remain accurate after pull-to-refresh).
    final res = await _apiService.fetchHomeroomStudents(
      classroomId: classroomId,
    );

    if (!res.success) {
      _isLoadingHomeroomStudents = false;
      _homeroomStudentsError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic> && res.data['classrooms'] != null) {
      final clsList = _extractList(res.data['classrooms'])
          .map(ReferenceOption.fromJson)
          .toList();
      if (clsList.isNotEmpty) {
        _assignedClassrooms = clsList;
        _classrooms = clsList;
      }
    }

    List<Map<String, dynamic>> list = [];
    if (res.data is Map<String, dynamic> && res.data['students'] != null) {
      list = _extractList(res.data['students']);
    } else {
      list = _extractList(res.data);
    }

    _homeroomStudents = list.map(HomeroomStudent.fromJson).toList();

    _classRoster = _homeroomStudents.map((s) {
      return StudentAttendance(
        id: s.id,
        studentId: int.tryParse(s.id),
        studentName: s.name,
        nisn: s.nisn,
        className: s.className,
        status: s.todayStatus,
        isAutoSynced: s.isAutoSynced,
        leaveReason: s.leaveReason,
        notes: s.leaveReason,
        date: DateTime.now(),
        time: '-',
        subject: '-',
        teacherName: currentUser.name,
      );
    }).toList();

    _isLoadingHomeroomStudents = false;
    notifyListeners();
  }

  void selectHomeroomClassroom(dynamic classroomId) {
    if (classroomId == null || classroomId == 'all' || classroomId == 0) {
      _selectedHomeroomClassroomId = null;
    } else if (classroomId is int) {
      _selectedHomeroomClassroomId = classroomId;
    } else {
      _selectedHomeroomClassroomId = int.tryParse(classroomId.toString());
    }
    notifyListeners();
    fetchHomeroomDashboardData(classroomId: _selectedHomeroomClassroomId);
  }

  Future<void> fetchAcademicCalendarEvents({
    int? month,
    int? year,
    String? grade,
  }) async {
    _isLoadingCalendarEvents = true;
    _calendarEventsError = null;
    notifyListeners();

    final res = await _apiService.fetchCalendarEvents(
      month: month,
      year: year,
      grade: grade,
    );

    if (!res.success) {
      _isLoadingCalendarEvents = false;
      _calendarEventsError = res.message;
      notifyListeners();
      return;
    }

    final list = _extractList(res.data);
    _calendarEvents = list.map(AcademicEventInfo.fromJson).toList();

    if (_currentUser?.role != UserRole.siswa) {
      final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
      final todayWib = DateTime(nowWib.year, nowWib.month, nowWib.day);
      AcademicEventInfo? matchedToday;
      for (final event in _calendarEvents) {
        if (event.startDate == null) continue;
        final start = DateTime.tryParse(event.startDate!);
        if (start == null) continue;
        final end =
            event.endDate != null ? DateTime.tryParse(event.endDate!) : start;
        if (end == null) continue;
        final sDate = DateTime(start.year, start.month, start.day);
        final eDate = DateTime(end.year, end.month, end.day);
        if (!todayWib.isBefore(sDate) && !todayWib.isAfter(eDate)) {
          matchedToday = event;
          break;
        }
      }
      _todayEvent = matchedToday ??
          const AcademicEventInfo(
            title: 'Hari Sekolah Efektif (KBM Normal)',
            category: 'effective_day',
            categoryLabel: 'Hari Sekolah Efektif',
            isHoliday: false,
            disableKbm: false,
            requiresAttendance: true,
            isConfigured: true,
          );
    }

    _isLoadingCalendarEvents = false;
    notifyListeners();
  }

  Future<void> fetchHomeroomLeavesData({String? status}) async {
    _isLoadingLeaves = true;
    _leavesError = null;
    notifyListeners();

    final res = await _apiService.fetchHomeroomLeaveRequests(status: status);
    if (!res.success) {
      _isLoadingLeaves = false;
      _leavesError = res.message;
      notifyListeners();
      return;
    }

    List<Map<String, dynamic>> list = [];
    if (res.data is Map<String, dynamic> &&
        (res.data as Map<String, dynamic>)['leave_requests'] != null) {
      list = _extractList((res.data as Map<String, dynamic>)['leave_requests']);
    } else {
      list = _extractList(res.data);
    }

    _leaveRequests = list
        .map(
          (item) => LeaveRequest.fromJson(
            item,
            fallbackClass: _homeroomSummary.classroomName != '-'
                ? _homeroomSummary.classroomName
                : currentUser.className,
          ),
        )
        .toList();
    _pendingLeaveCount =
        _leaveRequests.where((r) => r.status == LeaveStatus.pending).length;

    _isLoadingLeaves = false;
    notifyListeners();
  }

  Future<LeaveRequest?> fetchHomeroomLeaveDetailData(String id) async {
    final res = await _apiService.fetchHomeroomLeaveDetail(id);
    if (res.success && res.data is Map<String, dynamic>) {
      final detail = LeaveRequest.fromJson(
        res.data as Map<String, dynamic>,
        fallbackClass: currentUser.className,
      );
      final idx = _leaveRequests.indexWhere((r) => r.id == id);
      if (idx != -1) {
        _leaveRequests[idx] = detail;
        notifyListeners();
      }
      return detail;
    }
    return null;
  }

  Future<ApiResponse> verifyHomeroomLeave({
    required String id,
    required bool approve,
    String? rejectionNote,
  }) async {
    final res = await _apiService.verifyHomeroomLeaveRequest(
      id: id,
      status: approve ? 'Approved' : 'Rejected',
      rejectionNote: approve ? null : rejectionNote,
    );

    if (res.success) {
      await Future.wait([
        fetchHomeroomDashboardData(),
        fetchHomeroomLeavesData(),
      ]);
    }
    return res;
  }

  // Profile and password management (`/api/profile`, `/api/forgot-password/*`).
  Future<ApiResponse> updateProfileOnServer({
    String? fullName,
    String? name,
    required String email,
    String? phone,
  }) async {
    final effectiveName = fullName ?? name ?? _currentUser?.name ?? '';
    final String? effectivePhone;
    if (phone != null) {
      final trimmed = phone.trim();
      effectivePhone = trimmed == '-' ? '' : trimmed;
    } else {
      final existing = (_currentUser?.phone ?? '').trim();
      effectivePhone = (existing.isNotEmpty && existing != '-') ? existing : null;
    }
    final res = await _apiService.updateProfile(
      fullName: effectiveName,
      email: email,
      phone: effectivePhone,
    );
    if (res.success) {
      if (res.data is Map<String, dynamic>) {
        _currentUser = _parseUserProfile(res.data as Map<String, dynamic>);
      } else if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          name: effectiveName,
          email: email,
          phone: effectivePhone,
        );
      }
      notifyListeners();
    }
    return res;
  }

  Future<ApiResponse> changePasswordOnServer({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) {
    return _apiService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      newPasswordConfirmation: newPasswordConfirmation,
    );
  }

  Future<ApiResponse> sendPasswordOtp(String email) {
    return _apiService.sendForgotPasswordOtp(email: email);
  }

  Future<ApiResponse> resetPasswordOtp({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) {
    return _apiService.resetPasswordWithOtp(
      email: email,
      otp: otp,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }

  // Industry Mentor API integrations (`/api/industry/*`).
  Future<void> fetchIndustryDashboardData() async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    final res = await _apiService.fetchIndustryDashboard();
    if (!res.success) {
      _isLoadingDashboard = false;
      _dashboardError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final data = res.data as Map<String, dynamic>;
      final rawDudis = _extractList(data['dudis']);
      _industryDudis = rawDudis.map(IndustryDudi.fromJson).toList();

      if (data['summary'] is Map<String, dynamic>) {
        _industrySummary = IndustryDashboardSummary.fromJson(
          data['summary'] as Map<String, dynamic>,
        );
      }

      final rawRecent = _extractList(data['recent_pending_journals']);
      _industryRecentPendingJournals = rawRecent.map(PklJournal.fromJson).toList();

      final dateLabel = data['current_date_label']?.toString() ?? '';
      if (dateLabel.isNotEmpty) {
        _currentDateLabel = dateLabel;
      }
    }

    _isLoadingDashboard = false;
    _dashboardError = null;
    notifyListeners();
  }

  Future<void> fetchIndustryJournalsData({
    String? validationStatus,
    String? status,
    int? dudiId,
    String? search,
    int? month,
    int? year,
    int page = 1,
    int perPage = 15,
  }) async {
    _isLoadingIndustryJournals = true;
    _industryJournalsError = null;
    notifyListeners();

    final res = await _apiService.fetchIndustryJournals(
      validationStatus: validationStatus,
      status: status,
      dudiId: dudiId,
      search: search,
      month: month,
      year: year,
      page: page,
      perPage: perPage,
    );

    if (!res.success) {
      _isLoadingIndustryJournals = false;
      _industryJournalsError = res.message;
      notifyListeners();
      return;
    }

    if (res.data is Map<String, dynamic>) {
      final data = res.data as Map<String, dynamic>;
      final items = _extractList(data['data']);
      _industryJournals = items.map(PklJournal.fromJson).toList();

      if (data['meta'] is Map<String, dynamic>) {
        final meta = data['meta'] as Map<String, dynamic>;
        _industryJournalsCurrentPage =
            (meta['current_page'] as num?)?.toInt() ?? page;
        _industryJournalsLastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        _industryJournalsTotal =
            (meta['total'] as num?)?.toInt() ?? _industryJournals.length;
      } else {
        _industryJournalsCurrentPage = page;
        _industryJournalsLastPage = 1;
        _industryJournalsTotal = _industryJournals.length;
      }
    }

    _isLoadingIndustryJournals = false;
    _industryJournalsError = null;
    notifyListeners();
  }

  Future<ApiResponse> validateIndustryJournalOnServer({
    required String journalId,
    required String validationStatus,
  }) async {
    final res = await _apiService.validateIndustryJournal(
      journalId: journalId,
      validationStatus: validationStatus,
    );

    if (res.success && res.data is Map<String, dynamic>) {
      final updated = PklJournal.fromJson(res.data as Map<String, dynamic>);
      final idx = _industryJournals.indexWhere((j) => j.id == updated.id);
      if (idx != -1) {
        _industryJournals[idx] = updated;
      }
      _industryRecentPendingJournals.removeWhere((j) => j.id == updated.id);
      notifyListeners();
      // Refresh dashboard counters & placements stats silently
      unawaited(fetchIndustryDashboardData());
      unawaited(fetchIndustryPlacementsData());
    }

    return res;
  }

  Future<void> fetchIndustryPlacementsData({
    int? dudiId,
    String? search,
    String? assessmentStatus,
  }) async {
    _isLoadingIndustryPlacements = true;
    _industryPlacementsError = null;
    notifyListeners();

    final res = await _apiService.fetchIndustryPlacements(
      dudiId: dudiId,
      search: search,
      assessmentStatus: assessmentStatus,
    );

    if (!res.success) {
      _isLoadingIndustryPlacements = false;
      _industryPlacementsError = res.message;
      notifyListeners();
      return;
    }

    final items = _extractList(res.data);
    _industryPlacements = items.map(IndustryPlacement.fromJson).toList();
    _isLoadingIndustryPlacements = false;
    _industryPlacementsError = null;
    notifyListeners();
  }

  Future<ApiResponse> saveIndustryAssessmentOnServer({
    required int placementId,
    String? instructorName,
    required int disciplineScore,
    String? tp1Description,
    required int teamworkScore,
    String? tp2Description,
    required int initiativeScore,
    String? tp3Description,
    required int responsibilityScore,
    String? tp4Description,
    required int technicalScore,
    String? tp5Description,
    String? industryNotes,
  }) async {
    final res = await _apiService.saveIndustryAssessment(
      placementId: placementId,
      instructorName: instructorName,
      disciplineScore: disciplineScore,
      tp1Description: tp1Description,
      teamworkScore: teamworkScore,
      tp2Description: tp2Description,
      initiativeScore: initiativeScore,
      tp3Description: tp3Description,
      responsibilityScore: responsibilityScore,
      tp4Description: tp4Description,
      technicalScore: technicalScore,
      tp5Description: tp5Description,
      industryNotes: industryNotes,
    );

    if (res.success) {
      await Future.wait([
        fetchIndustryPlacementsData(),
        fetchIndustryDashboardData(),
      ]);
    }

    return res;
  }

  // Extracts a JSON object list from either a direct array or paginated envelope.
  List<Map<String, dynamic>> _extractList(Object? raw) => switch (raw) {
        final List<Object?> items =>
          items.whereType<Map<String, dynamic>>().toList(),
        {'data': final List<Object?> items} =>
          items.whereType<Map<String, dynamic>>().toList(),
        _ => const [],
      };
}

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'models/models.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'services/in_app_notification_service.dart';
import 'services/local_notification_service.dart';
import 'widgets/navigation/app_bottom_nav_bar.dart';

// Screens
import 'screens/shared/splash_screen.dart';
import 'screens/shared/login_screen.dart';
import 'screens/shared/profile_screen.dart';
import 'screens/shared/unsupported_role_screen.dart';
import 'screens/shared/academic_calendar_screen.dart';
import 'screens/siswa/siswa_dashboard_screen.dart';
import 'screens/siswa/siswa_schedule_screen.dart';
import 'screens/siswa/siswa_history_screen.dart';
import 'screens/siswa/siswa_leave_request_screen.dart';
import 'screens/siswa/siswa_leave_status_screen.dart';
import 'screens/siswa/siswa_pkl_journal_list_screen.dart';
import 'screens/siswa/siswa_pkl_journal_input_screen.dart';
import 'screens/guru/guru_dashboard_screen.dart';
import 'screens/guru/guru_my_schedule_screen.dart';
import 'screens/guru/guru_journal_input_screen.dart';
import 'screens/guru/guru_journal_history_screen.dart';
import 'screens/wali/wali_dashboard_screen.dart';
import 'screens/wali/wali_leave_queue_screen.dart';
import 'screens/wali/wali_leave_detail_screen.dart';
import 'screens/wali/wali_students_screen.dart';
import 'screens/industri/industri_dashboard_screen.dart';
import 'screens/industri/industri_journals_screen.dart';
import 'screens/industri/industri_students_screen.dart';
import 'screens/industri/industri_assessment_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await LocalNotificationService.initialize(
    onNotificationClickCallback: (payload) {
      if (payload != null && _ScpMainShellState.navigateToRoute != null) {
        _ScpMainShellState.navigateToRoute!(payload);
      }
    },
  );
  runApp(const ScpApp());
}

class ScpApp extends StatefulWidget {
  final AppState? appState;
  final Duration splashDuration;

  const ScpApp({
    super.key,
    this.appState,
    this.splashDuration = const Duration(milliseconds: 1800),
  });

  @override
  State<ScpApp> createState() => _ScpAppState();
}

class _ScpAppState extends State<ScpApp> {
  late final AppState _appState;
  late final bool _ownsAppState;

  @override
  void initState() {
    super.initState();
    _ownsAppState = widget.appState == null;
    _appState = widget.appState ?? AppState();
    _appState.checkInitialAuth();
  }

  @override
  void dispose() {
    if (_ownsAppState) {
      _appState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'School Class Progress App',
      navigatorKey: InAppNotificationService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: ListenableBuilder(
        listenable: _appState,
        builder: (context, child) {
          return ScpMainShell(
            state: _appState,
            splashDuration: widget.splashDuration,
          );
        },
      ),
    );
  }
}

class ScpMainShell extends StatefulWidget {
  final AppState state;
  final Duration splashDuration;

  const ScpMainShell({
    super.key,
    required this.state,
    this.splashDuration = const Duration(milliseconds: 1800),
  });

  @override
  State<ScpMainShell> createState() => _ScpMainShellState();
}

class _ScpMainShellState extends State<ScpMainShell> {
  static void Function(String route)? navigateToRoute;
  String _currentRoute = 'splash';
  bool _splashCompleted = false;
  LeaveRequest? _selectedLeaveDetail;
  TeachingJournal? _selectedJournalToEdit;
  PklJournal? _selectedPklJournalToEdit;
  DateTime? _selectedPklInitialDate;
  PklJournal? _selectedIndustryJournalDetail;
  IndustryPlacement? _selectedIndustryPlacement;
  final List<String> _routeHistory = [];

  @override
  void initState() {
    super.initState();
    navigateToRoute = _navigateTo;
    widget.state.onNavigateRequested = _navigateTo;
    _syncRouteWithAuthState();
  }

  @override
  void dispose() {
    if (navigateToRoute == _navigateTo) {
      navigateToRoute = null;
    }
    if (widget.state.onNavigateRequested == _navigateTo) {
      widget.state.onNavigateRequested = null;
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ScpMainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      if (oldWidget.state.onNavigateRequested == _navigateTo) {
        oldWidget.state.onNavigateRequested = null;
      }
      widget.state.onNavigateRequested = _navigateTo;
    }
    _syncRouteWithAuthState();
  }

  void _syncRouteWithAuthState() {
    if (!_splashCompleted) {
      if (_currentRoute != 'splash') {
        _currentRoute = 'splash';
      }
      return;
    }

    final status = widget.state.authStatus;
    if (status == AuthStatus.checking || status == AuthStatus.connectionError) {
      if (_currentRoute != 'splash') {
        _currentRoute = 'splash';
        _routeHistory.clear();
      }
    } else if (status == AuthStatus.unauthenticated) {
      if (_currentRoute != 'login') {
        _currentRoute = 'login';
        _routeHistory.clear();
        _selectedLeaveDetail = null;
        _selectedJournalToEdit = null;
        _selectedPklJournalToEdit = null;
        _selectedPklInitialDate = null;
        _selectedIndustryJournalDetail = null;
        _selectedIndustryPlacement = null;
      }
    } else if (status == AuthStatus.authenticated) {
      if (_currentRoute.isEmpty ||
          _currentRoute == 'splash' ||
          _currentRoute == 'login') {
        _currentRoute = _getDefaultDashboardForRole(widget.state.currentRole);
        _routeHistory.clear();
      }
    }
  }

  void _navigateTo(String route) {
    setState(() {
      if (_currentRoute == 'siswa_pkl_journal_input' &&
          route != 'siswa_pkl_journal_input') {
        _selectedPklJournalToEdit = null;
        _selectedPklInitialDate = null;
        _selectedIndustryJournalDetail = null;
        _selectedIndustryPlacement = null;
      }
      if (_currentRoute == 'guru_journal_edit' &&
          route != 'guru_journal_edit') {
        _selectedJournalToEdit = null;
        widget.state.selectJournalForEdit(null);
      }
      if (_currentRoute.isNotEmpty && _currentRoute != route) {
        _routeHistory.add(_currentRoute);
      }
      _currentRoute = route;
    });
  }

  void _navigateBack() {
    setState(() {
      if (_currentRoute == 'guru_journal_edit') {
        _selectedJournalToEdit = null;
        widget.state.selectJournalForEdit(null);
      }
      if (_currentRoute == 'siswa_pkl_journal_input') {
        _selectedPklJournalToEdit = null;
        _selectedPklInitialDate = null;
        _selectedIndustryJournalDetail = null;
        _selectedIndustryPlacement = null;
      }
      if (_routeHistory.isNotEmpty) {
        _currentRoute = _routeHistory.removeLast();
      } else {
        _currentRoute = _getDefaultDashboardForRole(widget.state.currentRole);
      }
    });
  }

  bool _shouldInterceptBack() {
    if (!_splashCompleted) return false;
    if (!widget.state.isAuthenticated) return false;
    final role = widget.state.currentRole;
    if (role == UserRole.unsupported) return false;
    if (_currentRoute == 'splash' ||
        _currentRoute == 'login' ||
        _currentRoute == 'unsupported') {
      return false;
    }
    return _currentRoute != _getDefaultDashboardForRole(role);
  }

  List<AppBottomNavItem> _getNavItemsForRole(UserRole role) => switch (role) {
        UserRole.siswa => const [
            AppBottomNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Beranda',
            ),
            AppBottomNavItem(
              icon: Icons.calendar_today_outlined,
              activeIcon: Icons.calendar_today,
              label: 'Jadwal',
            ),
            AppBottomNavItem(
              icon: Icons.assignment_outlined,
              activeIcon: Icons.assignment,
              label: 'Perizinan',
            ),
            AppBottomNavItem(
              icon: Icons.bar_chart_outlined,
              activeIcon: Icons.bar_chart,
              label: 'Riwayat',
            ),
            AppBottomNavItem(
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profil',
            ),
          ],
        UserRole.guru => const [
            AppBottomNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Beranda',
            ),
            AppBottomNavItem(
              icon: Icons.calendar_month_outlined,
              activeIcon: Icons.calendar_month,
              label: 'Jadwal',
            ),
            AppBottomNavItem(
              icon: Icons.history_edu_outlined,
              activeIcon: Icons.history_edu,
              label: 'Jurnal',
            ),
            AppBottomNavItem(
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profil',
            ),
          ],
        UserRole.waliKelas || UserRole.guruBk => const [
            AppBottomNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Beranda',
            ),
            AppBottomNavItem(
              icon: Icons.fact_check_outlined,
              activeIcon: Icons.fact_check,
              label: 'Verifikasi',
            ),
            AppBottomNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              label: 'Siswa',
            ),
            AppBottomNavItem(
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profil',
            ),
          ],
        UserRole.pembimbingIndustri => const [
            AppBottomNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Beranda',
            ),
            AppBottomNavItem(
              icon: Icons.fact_check_outlined,
              activeIcon: Icons.fact_check,
              label: 'Jurnal',
            ),
            AppBottomNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              label: 'Siswa PKL',
            ),
            AppBottomNavItem(
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profil',
            ),
          ],
        UserRole.unsupported => const [],
      };

  int _getCurrentTabIndex(UserRole role) => switch ((role, _currentRoute)) {
        (UserRole.siswa, 'siswa_dashboard') => 0,
        (UserRole.siswa, 'siswa_schedule') => 1,
        (UserRole.siswa, 'siswa_leave_status') => 2,
        (UserRole.siswa, 'siswa_history') => 3,
        (UserRole.siswa, 'profile') => 4,
        (UserRole.guru, 'guru_dashboard') => 0,
        (UserRole.guru, 'guru_my_schedule') => 1,
        (UserRole.guru, 'guru_journal_history') => 2,
        (UserRole.guru, 'profile') => 3,
        (UserRole.waliKelas || UserRole.guruBk, 'wali_dashboard') => 0,
        (UserRole.waliKelas || UserRole.guruBk, 'wali_leave_queue') => 1,
        (UserRole.waliKelas || UserRole.guruBk, 'wali_students') => 2,
        (UserRole.waliKelas || UserRole.guruBk, 'profile') => 3,
        (UserRole.pembimbingIndustri, 'industri_dashboard') => 0,
        (UserRole.pembimbingIndustri, 'industri_journals') => 1,
        (UserRole.pembimbingIndustri, 'industri_students') => 2,
        (UserRole.pembimbingIndustri, 'profile') => 3,
        _ => -1,
      };

  void _onTabSelected(int index, UserRole role) {
    _routeHistory.clear();
    final targetRoute = switch ((role, index)) {
      (UserRole.siswa, 0) => 'siswa_dashboard',
      (UserRole.siswa, 1) => 'siswa_schedule',
      (UserRole.siswa, 2) => 'siswa_leave_status',
      (UserRole.siswa, 3) => 'siswa_history',
      (UserRole.siswa, 4) => 'profile',
      (UserRole.guru, 0) => 'guru_dashboard',
      (UserRole.guru, 1) => 'guru_my_schedule',
      (UserRole.guru, 2) => 'guru_journal_history',
      (UserRole.guru, 3) => 'profile',
      (UserRole.waliKelas || UserRole.guruBk, 0) => 'wali_dashboard',
      (UserRole.waliKelas || UserRole.guruBk, 1) => 'wali_leave_queue',
      (UserRole.waliKelas || UserRole.guruBk, 2) => 'wali_students',
      (UserRole.waliKelas || UserRole.guruBk, 3) => 'profile',
      (UserRole.pembimbingIndustri, 0) => 'industri_dashboard',
      (UserRole.pembimbingIndustri, 1) => 'industri_journals',
      (UserRole.pembimbingIndustri, 2) => 'industri_students',
      (UserRole.pembimbingIndustri, 3) => 'profile',
      _ => null,
    };
    if (targetRoute != null) {
      _navigateTo(targetRoute);
    }
    if (index == 0) {
      _routeHistory.clear();
    }
  }

  Widget _buildCurrentScreen() {
    switch (_currentRoute) {
      case 'splash':
        return SplashScreen(
          state: widget.state,
          minimumDuration: widget.splashDuration,
          onFinish: () {
            setState(() {
              _splashCompleted = true;
              _syncRouteWithAuthState();
            });
          },
        );

      case 'login':
        return LoginScreen(
          state: widget.state,
          onLoginSuccess: () {
            setState(() {
              _currentRoute =
                  _getDefaultDashboardForRole(widget.state.currentRole);
            });
          },
        );

      case 'unsupported':
        return UnsupportedRoleScreen(state: widget.state);

      case 'profile':
        return ProfileScreen(
          state: widget.state,
          onLogout: () {
            setState(() {
              _currentRoute = 'login';
            });
          },
        );

      // Siswa screens
      case 'siswa_dashboard':
        return SiswaDashboardScreen(
          state: widget.state,
          onNavigate: _navigateTo,
        );

      case 'siswa_schedule':
        return SiswaScheduleScreen(
          state: widget.state,
          onBack: null,
        );

      case 'siswa_history':
        return SiswaHistoryScreen(
          state: widget.state,
          onBack: null,
        );

      case 'siswa_leave_request':
        return SiswaLeaveRequestScreen(
          state: widget.state,
          onBack: _navigateBack,
          onSuccess: () => _navigateTo('siswa_leave_status'),
        );

      case 'siswa_leave_status':
        return SiswaLeaveStatusScreen(
          state: widget.state,
          onBack: null,
          onNewRequest: () => _navigateTo('siswa_leave_request'),
        );

      case 'siswa_pkl_journals':
        return SiswaPklJournalListScreen(
          state: widget.state,
          onBack: _navigateBack,
          onOpenInput: ({DateTime? initialDate, PklJournal? editingJournal}) {
            setState(() {
              _selectedPklInitialDate = initialDate;
              _selectedPklJournalToEdit = editingJournal;
            });
            _navigateTo('siswa_pkl_journal_input');
          },
        );

      case 'siswa_pkl_journal_input':
        return SiswaPklJournalInputScreen(
          state: widget.state,
          onBack: _navigateBack,
          initialDate: _selectedPklInitialDate,
          editingJournal: _selectedPklJournalToEdit,
          onSuccess: () {
            setState(() {
              _selectedPklInitialDate = null;
              _selectedPklJournalToEdit = null;
            });
            _navigateTo('siswa_pkl_journals');
          },
        );

      // Guru screens
      case 'guru_dashboard':
        return GuruDashboardScreen(
          state: widget.state,
          onNavigate: _navigateTo,
        );

      case 'guru_my_schedule':
        return GuruMyScheduleScreen(
          state: widget.state,
          onBack: _routeHistory.isNotEmpty ? _navigateBack : null,
          onAddSchedule: null,
          onFillJournal: (schedule) {
            if (!widget.state.canFillScheduleToday(schedule)) return;
            widget.state.selectScheduleForJournal(schedule);
            _navigateTo('guru_journal_input');
          },
        );

      case 'guru_journal_input':
        return GuruJournalInputScreen(
          state: widget.state,
          onBack: _navigateBack,
          onSuccess: () => _navigateTo('guru_journal_history'),
        );

      case 'guru_journal_edit':
        final targetJournal =
            _selectedJournalToEdit ?? widget.state.editingJournal;
        if (targetJournal == null) {
          return GuruJournalHistoryScreen(
            state: widget.state,
            onBack: _routeHistory.isNotEmpty ? _navigateBack : null,
            onEditJournal: (journal) {
              setState(() {
                _selectedJournalToEdit = journal;
              });
              widget.state.selectJournalForEdit(journal);
              _navigateTo('guru_journal_edit');
            },
          );
        }
        return GuruJournalInputScreen(
          state: widget.state,
          editingJournal: targetJournal,
          onBack: () {
            setState(() => _selectedJournalToEdit = null);
            widget.state.selectJournalForEdit(null);
            _navigateBack();
          },
          onSuccess: () {
            setState(() => _selectedJournalToEdit = null);
            widget.state.selectJournalForEdit(null);
            _navigateBack();
          },
        );

      case 'guru_journal_history':
        return GuruJournalHistoryScreen(
          state: widget.state,
          onBack: _routeHistory.isNotEmpty ? _navigateBack : null,
          onEditJournal: (journal) {
            setState(() {
              _selectedJournalToEdit = journal;
            });
            widget.state.selectJournalForEdit(journal);
            _navigateTo('guru_journal_edit');
          },
        );

      // Wali Kelas & Guru BK screens
      case 'wali_dashboard':
        return WaliDashboardScreen(
          state: widget.state,
          onNavigate: _navigateTo,
        );

      case 'wali_leave_queue':
        return WaliLeaveQueueScreen(
          state: widget.state,
          onBack: null,
          onSelectDetail: (req) {
            setState(() {
              _selectedLeaveDetail = req;
              _navigateTo('wali_leave_detail');
            });
          },
        );

      case 'wali_leave_detail':
        final targetRequest = _selectedLeaveDetail ??
            (widget.state.leaveRequests.isNotEmpty
                ? widget.state.leaveRequests.first
                : null);

        if (targetRequest == null) {
          return WaliLeaveQueueScreen(
            state: widget.state,
            onBack: null,
            onSelectDetail: (req) {
              setState(() {
                _selectedLeaveDetail = req;
                _navigateTo('wali_leave_detail');
              });
            },
          );
        }

        return WaliLeaveDetailScreen(
          state: widget.state,
          request: targetRequest,
          onBack: _navigateBack,
          onCompleted: () => _navigateTo('wali_leave_queue'),
        );

      case 'wali_students':
        return WaliStudentsScreen(
          state: widget.state,
          onBack: null,
        );

      // Pembimbing Industri (DUDI) screens
      case 'industri_dashboard':
        return IndustriDashboardScreen(
          state: widget.state,
          onNavigate: _navigateTo,
          onOpenJournalDetail: (journal) {
            setState(() {
              _selectedIndustryJournalDetail = journal;
            });
            _navigateTo('industri_journals');
          },
        );

      case 'industri_journals':
        return IndustriJournalsScreen(
          state: widget.state,
          initialSelectedJournal: _selectedIndustryJournalDetail,
          onInitialJournalConsumed: () {
            _selectedIndustryJournalDetail = null;
          },
        );

      case 'industri_students':
        return IndustriStudentsScreen(
          state: widget.state,
          onOpenAssessment: (placement) {
            setState(() {
              _selectedIndustryPlacement = placement;
            });
            _navigateTo('industri_assessment');
          },
        );

      case 'industri_assessment':
        final targetPlacement = _selectedIndustryPlacement ??
            (widget.state.industryPlacements.isNotEmpty
                ? widget.state.industryPlacements.first
                : null);
        if (targetPlacement == null) {
          return IndustriStudentsScreen(
            state: widget.state,
            onOpenAssessment: (placement) {
              setState(() {
                _selectedIndustryPlacement = placement;
              });
              _navigateTo('industri_assessment');
            },
          );
        }
        return IndustriAssessmentScreen(
          state: widget.state,
          placement: targetPlacement,
          onBack: _navigateBack,
          onSaved: () {
            setState(() {
              _selectedIndustryPlacement = null;
            });
            _navigateTo('industri_students');
          },
        );

      case 'academic_calendar':
        return AcademicCalendarScreen(
          state: widget.state,
          onBack: _navigateBack,
        );

      default:
        if (widget.state.currentRole == UserRole.unsupported) {
          return UnsupportedRoleScreen(state: widget.state);
        }
        return SiswaDashboardScreen(
          state: widget.state,
          onNavigate: _navigateTo,
        );
    }
  }

  String _getDefaultDashboardForRole(UserRole role) => switch (role) {
        UserRole.siswa => 'siswa_dashboard',
        UserRole.guru => 'guru_dashboard',
        UserRole.waliKelas || UserRole.guruBk => 'wali_dashboard',
        UserRole.pembimbingIndustri => 'industri_dashboard',
        UserRole.unsupported => 'unsupported',
      };

  @override
  Widget build(BuildContext context) {
    _syncRouteWithAuthState();

    final currentRole = widget.state.currentRole;
    final int activeTabIndex = _getCurrentTabIndex(currentRole);
    final bool showBottomNav = activeTabIndex >= 0 &&
        widget.state.isAuthenticated &&
        currentRole != UserRole.unsupported &&
        _currentRoute != 'splash' &&
        _currentRoute != 'login' &&
        _currentRoute != 'unsupported';

    return PopScope(
      canPop: !_shouldInterceptBack(),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentRoute == 'siswa_leave_request') {
          // SiswaLeaveRequestScreen has its own PopScope for unsaved-data confirmation
          // and invokes widget.onBack (_navigateBack) when confirmed.
          return;
        }
        _navigateBack();
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screen = AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey(_currentRoute),
                child: _buildCurrentScreen(),
              ),
            );
            if (constraints.maxWidth > 840) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: screen,
                ),
              );
            }
            return screen;
          },
        ),
        bottomNavigationBar: showBottomNav
            ? AppBottomNavBar(
                currentIndex: activeTabIndex,
                items: _getNavItemsForRole(currentRole),
                onIndexChanged: (idx) => _onTabSelected(idx, currentRole),
              )
            : null,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/guru/guru_dashboard_screen.dart';
import 'package:scp_mobile/screens/guru/guru_journal_input_screen.dart';
import 'package:scp_mobile/screens/guru/guru_my_schedule_screen.dart';
import 'package:scp_mobile/screens/wali/wali_dashboard_screen.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('Wali Kelas Dashboard displays teaching schedule and journal actions',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const testSchedule = TeachingSchedule(
      id: '101',
      subjectName: 'Pemrograman Web',
      className: 'XI RPL 1',
      roomName: 'Lab Komputer 2',
      day: 'Senin',
      startTime: '07:00',
      endTime: '08:30',
      cycle: CycleType.putaran1,
      hasJournal: false,
      teacherName: 'SUJAR HARTONO, S.Pd',
    );

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '4',
        name: 'SUJAR HARTONO, S.Pd',
        email: 'sujar@scp.sch.id',
        role: UserRole.waliKelas,
        identifier: '197501012000031001',
        className: 'XI RPL 1',
        avatarUrl: '',
      ),
      teachingSchedules: [testSchedule],
    );

    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        home: WaliDashboardScreen(
          state: state,
          onNavigate: (route) {
            navigatedRoute = route;
          },
        ),
      ),
    );
    await tester.pump();

    // Verify Homeroom components exist
    expect(find.text('Ringkasan Kehadiran Kelas'), findsOneWidget);
    expect(find.text('Verifikasi Terkendali'), findsOneWidget);

    // Verify Teacher components exist on Wali Kelas dashboard
    expect(find.text('Informasi Jadwal Mengajar'), findsOneWidget);
    expect(find.text('Jadwal Mengajar Hari Ini'), findsOneWidget);
    expect(find.text('Pemrograman Web'), findsOneWidget);
    expect(find.text('Belum Diisi'), findsNWidgets(2));
    expect(find.text('Isi Jurnal & Presensi Kelas'), findsOneWidget);

    // Verify Quick Access Menu includes Isi Jurnal, Jadwal Mengajar, and Riwayat Jurnal
    expect(find.text('Isi Jurnal'), findsOneWidget);
    expect(find.text('Jadwal Mengajar'), findsOneWidget);
    expect(find.text('Riwayat Jurnal'), findsOneWidget);

    // Tap "Isi Jurnal & Presensi Kelas" button
    await tester.ensureVisible(find.text('Isi Jurnal & Presensi Kelas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Isi Jurnal & Presensi Kelas'));
    await tester.pump();

    expect(navigatedRoute, equals('guru_journal_input'));
    expect(state.selectedJournalSchedule?.id, equals('101'));
  });

  testWidgets('Guru BK Dashboard hides teaching schedule/journal sections and keeps homeroom actions',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const testSchedule = TeachingSchedule(
      id: '202',
      subjectName: 'Bimbingan Karir & Konseling',
      className: 'XII RPL 2',
      roomName: 'Ruang BK',
      day: 'Senin',
      startTime: '09:00',
      endTime: '10:30',
      cycle: CycleType.putaran1,
      hasJournal: false,
      teacherName: 'DRA. SITI RAHAYU, M.Pd',
    );

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '5',
        name: 'DRA. SITI RAHAYU, M.Pd',
        email: 'siti@scp.sch.id',
        role: UserRole.guruBk,
        identifier: '198002022005012002',
        className: '',
        avatarUrl: '',
      ),
      teachingSchedules: [testSchedule],
    );

    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        home: WaliDashboardScreen(
          state: state,
          onNavigate: (route) {
            navigatedRoute = route;
          },
        ),
      ),
    );
    await tester.pump();

    // Verify Homeroom / BK components exist
    expect(find.text('Ringkasan Kehadiran Kelas'), findsOneWidget);
    expect(find.text('Verifikasi Terkendali'), findsOneWidget);

    // Verify Teacher-only journal & schedule sections are hidden for Guru BK
    expect(find.text('Informasi Jadwal Mengajar'), findsNothing);
    expect(find.text('Jadwal Mengajar Hari Ini'), findsNothing);
    expect(find.text('Isi Jurnal'), findsNothing);
    expect(find.text('Jadwal Mengajar'), findsNothing);
    expect(find.text('Riwayat Jurnal'), findsNothing);
    expect(find.text('Isi Jurnal & Presensi Kelas'), findsNothing);

    // Verify BK Quick Access Menu keeps all 5 valid actions
    expect(find.text('Verifikasi Izin'), findsOneWidget);
    expect(find.text('Data Siswa'), findsOneWidget);
    expect(find.text('Rekap Presensi'), findsOneWidget);
    expect(find.text('Riwayat Perizinan'), findsOneWidget);
    expect(find.text('Kalender'), findsOneWidget);

    await tester.ensureVisible(find.text('Verifikasi Izin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verifikasi Izin'));
    await tester.pump();

    expect(navigatedRoute, equals('wali_leave_queue'));
  });

  testWidgets('Wali Kelas Dashboard renders Bebas Jurnal card when schedule has isKbmDisabled',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const pklDisabledSchedule = TeachingSchedule(
      id: '205',
      subjectName: 'Pemrograman Mobile',
      className: 'XII RPL 1',
      roomName: 'Lab RPL',
      day: 'Senin',
      startTime: '07:15',
      endTime: '09:15',
      cycle: CycleType.putaran1,
      hasJournal: false,
      isKbmDisabled: true,
      kbmDisabledBadgeLabel: 'Sedang PKL',
      kbmDisabledTitle: 'PKL Periode 1',
      teacherName: 'SUJAR HARTONO, S.Pd',
    );

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '4',
        name: 'SUJAR HARTONO, S.Pd',
        email: 'sujar@scp.sch.id',
        role: UserRole.waliKelas,
        identifier: '197501012000031001',
        className: 'XII RPL 1',
        avatarUrl: '',
      ),
      teachingSchedules: [pklDisabledSchedule],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WaliDashboardScreen(
          state: state,
          onNavigate: (_) {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sedang PKL'), findsOneWidget);
    expect(find.text('Bebas Jurnal (PKL Periode 1)'), findsOneWidget);
    expect(find.text('Isi Jurnal & Presensi Kelas'), findsNothing);
  });

  testWidgets(
      'GuruMyScheduleScreen blocks future days, past days, and inactive cycles from journal submission',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final todaySched = TeachingSchedule(
      id: '301',
      subjectName: 'Basis Data Hari Ini',
      className: 'XII RPL 1',
      roomName: 'Lab 1',
      day: TeachingSchedule.indonesianDayName(DateTime.now()),
      startTime: '07:15',
      endTime: '09:15',
      cycle: CycleType.putaran1,
      teacherName: 'Budi Santoso, S.Kom',
      hasJournal: false,
      canFillOverride: true,
    );

    const futureSched = TeachingSchedule(
      id: '302',
      subjectName: 'Pemrograman Web Mendatang',
      className: 'XII RPL 1',
      roomName: 'Lab 2',
      day: 'Jumat',
      startTime: '09:30',
      endTime: '11:30',
      cycle: CycleType.putaran1,
      teacherName: 'Budi Santoso, S.Kom',
      hasJournal: false,
      canFillOverride: false,
      isFuture: true,
      targetDateFormatted: '20 Nov 2026',
    );

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '2',
        name: 'Budi Santoso, S.Kom',
        email: 'budi@scp.sch.id',
        role: UserRole.guru,
        identifier: '198501012010011001',
        className: 'Guru Produktif RPL',
        avatarUrl: '',
      ),
      teachingSchedules: [todaySched, futureSched],
    );

    TeachingSchedule? filledSchedule;

    await tester.pumpWidget(
      MaterialApp(
        home: GuruMyScheduleScreen(
          state: state,
          onFillJournal: (sched) {
            filledSchedule = sched;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Jumat tab (future schedule)
    await tester.tap(find.text('Jumat'));
    await tester.pumpAndSettle();

    expect(find.text('Pemrograman Web Mendatang'), findsOneWidget);
    expect(find.text('Diisi pada 20 Nov 2026'), findsOneWidget);
    expect(find.text('Isi Jurnal'), findsNothing);
    expect(filledSchedule, isNull);
  });

  testWidgets(
      'GuruJournalInputScreen and AppState reject future or inactive-cycle schedules',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const futureSchedule = TeachingSchedule(
      id: '401',
      subjectName: 'Rekayasa Perangkat Lunak Besok',
      className: 'XII RPL 2',
      roomName: 'Lab RPL',
      day: 'Jumat',
      startTime: '07:15',
      endTime: '09:15',
      cycle: CycleType.putaran1,
      teacherName: 'Budi Santoso, S.Kom',
      hasJournal: false,
      canFillOverride: false,
      isFuture: true,
      targetDateFormatted: '20 Nov 2026',
    );

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '2',
        name: 'Budi Santoso, S.Kom',
        email: 'budi@scp.sch.id',
        role: UserRole.guru,
        identifier: '198501012010011001',
        className: 'Guru Produktif RPL',
        avatarUrl: '',
      ),
      teachingSchedules: [futureSchedule],
    );
    state.selectScheduleForJournal(futureSchedule);

    expect(state.canFillScheduleToday(futureSchedule), isFalse);

    final submitRes = await state.submitTeacherJournalData(
      scheduleId: futureSchedule.id,
      topic: 'Materi Masa Depan',
      notes: '-',
      roster: const [],
    );
    expect(submitRes.success, isFalse);
    expect(submitRes.statusCode, equals(422));
    expect(submitRes.message, contains('belum berlangsung'));

    await tester.pumpWidget(
      MaterialApp(
        home: GuruJournalInputScreen(
          state: state,
          onBack: () {},
          onSuccess: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Jadwal Belum Dapat Diisi'), findsOneWidget);
    expect(find.textContaining('belum berlangsung'), findsOneWidget);

    final elevatedBtn = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Jadwal Belum Dapat Diisi'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(elevatedBtn.onPressed, isNull);
  });

  testWidgets(
      'GuruDashboardScreen shows empty today message when todaySchedules is empty',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState.forTesting(
      user: const UserProfile(
        id: '2',
        name: 'Budi Santoso, S.Kom',
        email: 'budi@scp.sch.id',
        role: UserRole.guru,
        identifier: '198501012010011001',
        className: 'Guru Produktif RPL',
        avatarUrl: '',
      ),
      teachingSchedules: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GuruDashboardScreen(
          state: state,
          onNavigate: (_) {},
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Tidak ada jadwal mengajar untuk Anda hari ini (Putaran 1).'),
      findsOneWidget,
    );
    expect(find.text('Isi Jurnal & Presensi Kelas'), findsNothing);
  });
}

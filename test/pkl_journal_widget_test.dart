import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/guru/guru_dashboard_screen.dart';
import 'package:scp_mobile/screens/siswa/siswa_dashboard_screen.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });
  testWidgets(
    'SiswaDashboardScreen displays PKL reminder, menu, and disabled schedule during active PKL',
    (WidgetTester tester) async {
      final state = AppState.forTesting(
        user: const UserProfile(
          id: '1282',
          name: 'Aditya Prasetyo',
          identifier: '17792',
          role: UserRole.siswa,
          className: 'XII RPL 2',
          email: 'aditya@smk.sch.id',
          avatarUrl: '',
        ),
        pklStatus: const PklStatus(
          isActive: true,
          isPklToday: true,
          isMandatoryToday: true,
          eventTitle: 'PKL Kelas XII',
          startDate: '2026-12-14',
          endDate: '2027-04-14',
          hasFilledToday: false,
          canFillToday: true,
          pendingDates: [
            PklPendingDate(
              date: '2026-12-14',
              dateLabel: 'Senin, 14 Des 2026',
              deadlineLabel: 'Besok, 23:59 WIB',
            ),
          ],
          deadlineLabel: 'Batas pengisian hari ini: Besok, 23:59 WIB',
        ),
        isKbmDisabledToday: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SiswaDashboardScreen(
            state: state,
            onNavigate: (_) {},
          ),
        ),
      );

      expect(find.text('Pengingat Pengisian Jurnal PKL'), findsOneWidget);
      expect(find.text('Isi Jurnal PKL Sekarang'), findsOneWidget);
      expect(find.text('Jurnal PKL'), findsOneWidget);
      expect(
        find.textContaining('Jadwal Pelajaran Hari Ini Dinonaktifkan'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SiswaDashboardScreen hides PKL reminder and menu outside PKL period',
    (WidgetTester tester) async {
      final state = AppState.forTesting(
        user: const UserProfile(
          id: '1001',
          name: 'Budi Santoso',
          identifier: '18001',
          role: UserRole.siswa,
          className: 'X RPL 1',
          email: 'budi@smk.sch.id',
          avatarUrl: '',
        ),
        pklStatus: PklStatus.inactive(),
        isKbmDisabledToday: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SiswaDashboardScreen(
            state: state,
            onNavigate: (_) {},
          ),
        ),
      );

      expect(find.text('Pengingat Pengisian Jurnal PKL'), findsNothing);
      expect(find.text('Jurnal PKL'), findsNothing);
    },
  );

  testWidgets(
    'GuruDashboardScreen shows Sedang PKL and Bebas Jurnal for KBM-disabled class',
    (WidgetTester tester) async {
      final state = AppState.forTesting(
        user: const UserProfile(
          id: '90',
          name: 'Widodo, S.Pd',
          identifier: 'guru_22',
          role: UserRole.guru,
          className: 'Guru',
          email: 'guru22@smk.sch.id',
          avatarUrl: '',
        ),
        teachingSchedules: const [
          TeachingSchedule(
            id: '5170',
            day: 'Senin',
            startTime: '07:15',
            endTime: '08:35',
            className: 'XII MP 1',
            roomName: 'Ruang 4',
            subjectName: 'Pendidikan Pancasila',
            cycle: CycleType.putaran1,
            teacherName: 'Widodo, S.Pd',
            hasJournal: false,
            isKbmDisabled: true,
            kbmDisabledBadgeLabel: 'Sedang PKL',
            kbmDisabledTitle: 'PKL Kelas XII',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: GuruDashboardScreen(
            state: state,
            onNavigate: (_) {},
          ),
        ),
      );

      expect(find.text('Sedang PKL'), findsOneWidget);
      expect(find.text('Bebas Jurnal (PKL Kelas XII)'), findsOneWidget);
      expect(find.text('Isi Jurnal & Presensi Kelas'), findsNothing);
    },
  );
}

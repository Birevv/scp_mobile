import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/guru/guru_journal_history_screen.dart';
import 'package:scp_mobile/screens/siswa/siswa_history_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/state/app_state.dart';
import 'package:scp_mobile/utils/month_period_helper.dart';

void main() {
  const guruUser = UserProfile(
    id: '2',
    name: 'Budi Santoso, S.Kom',
    identifier: '198501012010011001',
    role: UserRole.guru,
    roleBadge: 'Guru',
    className: '-',
    email: 'budi@smkn1bantul.sch.id',
    avatarUrl: '',
  );

  const siswaUser = UserProfile(
    id: '10',
    name: 'Andi Pratama',
    identifier: '0081234567',
    role: UserRole.siswa,
    roleBadge: 'Siswa',
    className: 'XII RPL 1',
    email: 'andi@smkn1bantul.sch.id',
    avatarUrl: '',
  );

  test('MonthPeriodHelper menghasilkan 12 bulan dinamis lintas tahun + Semua Bulan', () {
    final ref = DateTime(2027, 2, 10);
    final options = MonthPeriodHelper.generateOptions(referenceDate: ref);
    final current = MonthPeriodHelper.currentMonthOption(referenceDate: ref);

    expect(current.month, 2);
    expect(current.year, 2027);
    expect(current.label, 'Februari 2027');

    // 1 opsi 'Semua Bulan' + 12 bulan mundur
    expect(options.length, 13);
    expect(options.first.isAll, isTrue);
    expect(options.first.label, 'Semua Bulan');
    expect(options[1], current);
    expect(options[2].label, 'Januari 2027');
    expect(options[3].label, 'Desember 2026');
    expect(options.last.label, 'Maret 2026');
  });

  testWidgets('GuruJournalHistoryScreen default bulan berjalan & mendukung Semua Bulan tanpa overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final capturedQueries = <Map<String, String>>[];
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/teacher/journals')) {
        capturedQueries.add(request.url.queryParameters);
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'data': [
                {
                  'id': 99,
                  'schedule_id': 7,
                  'date': '2026-12-14',
                  'time_slot': '07:15 - 08:35 WIB',
                  'subject_name': 'Pemrograman Mobile',
                  'classroom_name': 'XII RPL 1',
                  'room_name': 'Lab RPL',
                  'cycle_type': 'Putaran 1',
                  'teaching_material': 'Integrasi API Dinamis',
                  'notes': 'Berjalan lancar',
                  'attendance_count': 30,
                  'present_count': 29,
                  'permission_count': 1,
                  'sick_count': 0,
                  'absent_count': 0,
                },
              ],
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => GuruJournalHistoryScreen(
            state: state,
            referenceDate: DateTime(2026, 12, 14),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Pemrograman Mobile'), findsOneWidget);
    expect(capturedQueries, isNotEmpty);
    expect(capturedQueries.last['month'], '12');
    expect(capturedQueries.last['year'], '2026');

    // Ganti ke "Semua Bulan"
    await tester.tap(find.byType(DropdownButton<MonthPeriodOption>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua Bulan').last);
    await tester.pumpAndSettle();

    expect(capturedQueries.last.containsKey('month'), isFalse);
    expect(capturedQueries.last.containsKey('year'), isFalse);

    // Ganti ke "November 2026"
    await tester.tap(find.byType(DropdownButton<MonthPeriodOption>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('November 2026').last);
    await tester.pumpAndSettle();

    expect(capturedQueries.last['month'], '11');
    expect(capturedQueries.last['year'], '2026');
  });

  testWidgets('SiswaHistoryScreen default bulan berjalan & mendukung Semua Bulan tanpa overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final capturedQueries = <Map<String, String>>[];
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/student/attendance-history')) {
        capturedQueries.add(request.url.queryParameters);
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'data': [
                {
                  'id': 1,
                  'date': '2026-12-14',
                  'time_slot': '07:15 - 08:35',
                  'subject_name': 'Pemrograman Mobile',
                  'teacher_name': 'Budi Santoso, S.Kom',
                  'status': 'Hadir',
                  'notes': null,
                },
              ],
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: siswaUser,
      apiService: ApiService(client: mockClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => SiswaHistoryScreen(
            state: state,
            referenceDate: DateTime(2026, 12, 14),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Pemrograman Mobile'), findsOneWidget);
    expect(capturedQueries, isNotEmpty);
    expect(capturedQueries.last['month'], '12');
    expect(capturedQueries.last['year'], '2026');

    // Ganti ke "Semua Bulan"
    await tester.tap(find.byType(DropdownButton<MonthPeriodOption>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua Bulan').last);
    await tester.pumpAndSettle();

    expect(capturedQueries.last.containsKey('month'), isFalse);
    expect(capturedQueries.last.containsKey('year'), isFalse);
  });
}

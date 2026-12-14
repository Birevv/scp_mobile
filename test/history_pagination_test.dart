import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/guru/guru_journal_history_screen.dart';
import 'package:scp_mobile/screens/siswa/siswa_history_screen.dart';
import 'package:scp_mobile/screens/siswa/siswa_leave_status_screen.dart';
import 'package:scp_mobile/screens/siswa/siswa_pkl_journal_list_screen.dart';
import 'package:scp_mobile/screens/wali/wali_leave_queue_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/services/token_storage_service.dart';
import 'package:scp_mobile/state/app_state.dart';
import 'package:scp_mobile/theme/app_theme.dart';
import 'package:scp_mobile/widgets/navigation/list_pagination_bar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('History pagination (5 items per page across all 5 history screens)', () {
    testWidgets(
      'SiswaPklJournalListScreen paginates 5 per page via server API and renders cleanly at 360px',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final requestedQueries = <Map<String, String>>[];
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/student/pkl-journals')) {
            requestedQueries.add(request.url.queryParameters);
            final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
            final items = page == 1
                ? List.generate(
                    5,
                    (i) => {
                      'id': i + 1,
                      'date': '2026-12-${(14 - i).toString().padLeft(2, '0')}',
                      'date_formatted': '${14 - i} Des 2026',
                      'status': 'Hadir',
                      'work_mode': 'WFO',
                      'workplace_name': 'BKD DIY',
                      'activity_description': 'Kegiatan PKL ke-${i + 1}',
                    },
                  )
                : [
                    {
                      'id': 6,
                      'date': '2026-12-09',
                      'date_formatted': '09 Des 2026',
                      'status': 'Hadir',
                      'work_mode': 'WFO',
                      'workplace_name': 'BKD DIY',
                      'activity_description': 'Kegiatan PKL ke-6',
                    },
                  ];
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'pkl_status': {
                    'is_active': true,
                    'event_title': 'Pelaksanaan PKL',
                    'filled_count': 6,
                    'has_filled_today': true,
                  },
                  'journals': {
                    'data': items,
                    'meta': {
                      'current_page': page,
                      'last_page': 2,
                      'per_page': 5,
                      'total': 6,
                    },
                  },
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'success': true, 'data': <dynamic>[]}), 200);
        });

        final api = ApiService(client: mockClient);
        final state = AppState.forTesting(
          apiService: api,
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '1',
            name: 'Siswa PKL',
            identifier: '001122',
            role: UserRole.siswa,
            className: 'XII RPL 1',
            email: 'siswa@smk.test',
            avatarUrl: '',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: ListenableBuilder(
              listenable: state,
              builder: (_, _) => SiswaPklJournalListScreen(
                state: state,
                onBack: () {},
                onOpenInput: ({initialDate, editingJournal}) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(requestedQueries.first['page'], '1');
        expect(requestedQueries.first['per_page'], '5');
        expect(find.text('Kegiatan PKL ke-1'), findsOneWidget);
        expect(find.text('Kegiatan PKL ke-5'), findsOneWidget);
        expect(find.text('Kegiatan PKL ke-6'), findsNothing);
        expect(find.text('Hal 1 / 2'), findsOneWidget);

        final nextBtn = find.byIcon(Icons.chevron_right_rounded);
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(requestedQueries.last['page'], '2');
        expect(requestedQueries.last['per_page'], '5');
        expect(find.text('Kegiatan PKL ke-6'), findsOneWidget);
        expect(find.text('Kegiatan PKL ke-1'), findsNothing);
        expect(find.text('Hal 2 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'GuruJournalHistoryScreen paginates 5 per page via server API',
      (tester) async {
        final requestedQueries = <Map<String, String>>[];
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/teacher/journals')) {
            requestedQueries.add(request.url.queryParameters);
            final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
            final items = page == 1
                ? List.generate(
                    5,
                    (i) => {
                      'id': i + 1,
                      'schedule_id': 10,
                      'date': '2026-12-${(14 - i).toString().padLeft(2, '0')}',
                      'subject_name': 'Mapel ${i + 1}',
                      'classroom_name': 'XI RPL 1',
                      'teaching_material': 'Materi Mengajar ${i + 1}',
                      'present_count': 30,
                      'permission_count': 0,
                      'sick_count': 0,
                      'absent_count': 0,
                    },
                  )
                : [
                    {
                      'id': 6,
                      'schedule_id': 10,
                      'date': '2026-12-09',
                      'subject_name': 'Mapel 6',
                      'classroom_name': 'XI RPL 1',
                      'teaching_material': 'Materi Mengajar 6',
                      'present_count': 28,
                      'permission_count': 1,
                      'sick_count': 1,
                      'absent_count': 0,
                    },
                  ];
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'data': items,
                  'meta': {
                    'current_page': page,
                    'last_page': 2,
                    'per_page': 5,
                    'total': 6,
                  },
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'success': true, 'data': <dynamic>[]}), 200);
        });

        final state = AppState.forTesting(
          apiService: ApiService(client: mockClient),
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '2',
            name: 'Pak Guru',
            identifier: '19800101',
            role: UserRole.guru,
            className: 'Guru Mapel',
            email: 'guru@smk.test',
            avatarUrl: '',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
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

        expect(requestedQueries.first['page'], '1');
        expect(requestedQueries.first['per_page'], '5');
        expect(find.text('Materi Mengajar 1'), findsOneWidget);
        expect(find.text('Materi Mengajar 5'), findsOneWidget);
        expect(find.text('Materi Mengajar 6'), findsNothing);
        expect(find.text('Hal 1 / 2'), findsOneWidget);

        final nextBtn = find.byIcon(Icons.chevron_right_rounded);
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(requestedQueries.last['page'], '2');
        expect(find.text('Materi Mengajar 6'), findsOneWidget);
        expect(find.text('Materi Mengajar 1'), findsNothing);
        expect(find.text('Hal 2 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'SiswaHistoryScreen shows 5 items per page while preserving total counters',
      (tester) async {
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/student/attendance-history')) {
            final items = List.generate(
              7,
              (i) => {
                'id': i + 1,
                'date': '2026-12-${(14 - i).toString().padLeft(2, '0')}',
                'subject_name': 'Pelajaran Ke-${i + 1}',
                'teacher_name': 'Guru ${i + 1}',
                'status': 'Hadir',
              },
            );
            return http.Response(
              jsonEncode({'success': true, 'data': {'data': items}}),
              200,
            );
          }
          return http.Response(jsonEncode({'success': true, 'data': <dynamic>[]}), 200);
        });

        final state = AppState.forTesting(
          apiService: ApiService(client: mockClient),
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '1',
            name: 'Siswa Uji',
            identifier: '001',
            role: UserRole.siswa,
            className: 'XI RPL 1',
            email: 'siswa@smk.test',
            avatarUrl: '',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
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

        // Total counter still reflects all 7 records
        expect(find.text('7'), findsOneWidget);
        expect(find.text('Pelajaran Ke-1'), findsOneWidget);
        expect(find.text('Pelajaran Ke-5'), findsOneWidget);
        expect(find.text('Pelajaran Ke-6'), findsNothing);
        expect(find.text('Hal 1 / 2'), findsOneWidget);

        final nextBtn = find.byIcon(Icons.chevron_right_rounded);
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pelajaran Ke-6'), findsOneWidget);
        expect(find.text('Pelajaran Ke-7'), findsOneWidget);
        expect(find.text('Pelajaran Ke-1'), findsNothing);
        expect(find.text('Hal 2 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'SiswaLeaveStatusScreen and WaliLeaveQueueScreen paginate 5 items per page',
      (tester) async {
        final leaves = List.generate(
          6,
          (i) => LeaveRequest(
            id: 'lr-${i + 1}',
            studentName: 'Siswa Izin ${i + 1}',
            nisn: '200${i + 1}',
            className: 'XI RPL 1',
            type: LeaveType.izin,
            startDate: DateTime(2026, 12, 14 - i),
            endDate: DateTime(2026, 12, 14 - i),
            reason: 'Alasan Izin Ke-${i + 1}',
            status: LeaveStatus.pending,
            submittedAt: DateTime(2026, 12, 14 - i),
          ),
        );

        final studentState = AppState.forTesting(
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '1',
            name: 'Siswa Izin 1',
            identifier: '2001',
            role: UserRole.siswa,
            className: 'XI RPL 1',
            email: 'siswa@smk.test',
            avatarUrl: '',
          ),
          leaveRequests: leaves,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SiswaLeaveStatusScreen(
              state: studentState,
              onNewRequest: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alasan Izin Ke-1'), findsOneWidget);
        expect(find.text('Alasan Izin Ke-5'), findsOneWidget);
        expect(find.text('Alasan Izin Ke-6'), findsNothing);
        expect(find.text('Hal 1 / 2'), findsOneWidget);

        final nextStudent = find.text('Berikutnya');
        await tester.ensureVisible(nextStudent);
        await tester.tap(nextStudent);
        await tester.pumpAndSettle();

        expect(find.text('Alasan Izin Ke-6'), findsOneWidget);
        expect(find.text('Hal 2 / 2'), findsOneWidget);

        // Now verify WaliLeaveQueueScreen with the same 6 pending items
        final waliState = AppState.forTesting(
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '9',
            name: 'Bu Wali',
            identifier: '198501',
            role: UserRole.waliKelas,
            className: 'XI RPL 1',
            email: 'wali@smk.test',
            avatarUrl: '',
          ),
          leaveRequests: leaves,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: WaliLeaveQueueScreen(
              state: waliState,
              onSelectDetail: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Siswa Izin 1'), findsOneWidget);
        expect(find.text('Siswa Izin 5'), findsOneWidget);
        expect(find.text('Siswa Izin 6'), findsNothing);
        expect(find.text('Hal 1 / 2'), findsOneWidget);

        final nextWali = find.text('Berikutnya');
        await tester.ensureVisible(nextWali);
        await tester.tap(nextWali);
        await tester.pumpAndSettle();

        expect(find.text('Siswa Izin 6'), findsOneWidget);
        expect(find.text('Hal 2 / 2'), findsOneWidget);
      },
    );

    testWidgets('ListPaginationBar hides when totalPages <= 1 and fits 320px width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ListPaginationBar(
                    currentPage: 1,
                    totalPages: 1,
                    totalItems: 3,
                    onPageChanged: (_) {},
                  ),
                  ListPaginationBar(
                    currentPage: 2,
                    totalPages: 4,
                    totalItems: 18,
                    onPageChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hal 1 / 1'), findsNothing);
      expect(find.text('Hal 2 / 4'), findsOneWidget);
      expect(find.text('6-10 dari 18'), findsOneWidget);
    });
  });
}

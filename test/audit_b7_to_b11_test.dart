import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/shared/profile_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/services/token_storage_service.dart';
import 'package:scp_mobile/state/app_state.dart';
import 'package:scp_mobile/theme/app_theme.dart';
import 'package:scp_mobile/widgets/lists/vertical_timeline_schedule.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('Audit B7: Complete session cleanup on logout', () {
    test(
      'logout resets assignedClassrooms, todayEvent, activeCycle, and loading/error states',
      () async {
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/logout')) {
            return http.Response(jsonEncode({'success': true}), 200);
          }
          return http.Response(
            jsonEncode({'success': true, 'data': <dynamic>[]}),
            200,
          );
        });

        final api = ApiService(client: mockClient);
        final storage = MemoryTokenStorage();
        await storage.saveToken('token-123');
        api.setAuthToken('token-123');

        final state = AppState.forTesting(
          apiService: api,
          tokenStorage: storage,
          user: const UserProfile(
            id: '10',
            name: 'Wali Uji',
            identifier: '19800101',
            role: UserRole.waliKelas,
            className: 'XI RPL 1',
            email: 'wali@smk.test',
            avatarUrl: '',
          ),
          classrooms: const [
            ReferenceOption(id: 12, name: 'XI RPL 1'),
            ReferenceOption(id: 13, name: 'XI RPL 2'),
          ],
          todayEvent: const AcademicEventInfo(
            id: 9,
            title: 'Ujian Tengah Semester',
            category: 'ujian',
            categoryLabel: 'Ujian',
            isConfigured: true,
          ),
        );
        state.selectHomeroomClassroom(12);

        await state.logout();

        expect(state.authStatus, AuthStatus.unauthenticated);
        expect(state.assignedClassrooms, isEmpty);
        expect(state.selectedHomeroomClassroomId, isNull);
        expect(state.activeCycle, CycleType.putaran1);
        expect(state.todayEvent.category, 'unconfigured');
        expect(state.todayEvent.isConfigured, isFalse);
        expect(state.isLoadingDashboard, isFalse);
        expect(state.isLoadingLeaves, isFalse);
        expect(state.isLoadingHomeroomStudents, isFalse);
        expect(state.isLoadingCalendarEvents, isFalse);
        expect(state.homeroomStudentsError, isNull);
        expect(state.calendarEventsError, isNull);
      },
    );
  });

  group('Audit B8: Homeroom students refresh preserves all assigned classes', () {
    test(
      'fetchHomeroomStudentsData without classroomId ignores selected dashboard filter',
      () async {
        final capturedQueries = <Map<String, String>>[];
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/homeroom/students')) {
            capturedQueries.add(request.url.queryParameters);
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'full_name': 'Siswa Kelas A',
                    'nisn': '1001',
                    'classroom_id': 10,
                    'classroom_name': 'XI RPL 1',
                    'today_status': 'Hadir',
                  },
                  {
                    'id': 2,
                    'full_name': 'Siswa Kelas B',
                    'nisn': '1002',
                    'classroom_id': 20,
                    'classroom_name': 'XI RPL 2',
                    'today_status': 'Hadir',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': <String, dynamic>{}}),
            200,
          );
        });

        final api = ApiService(client: mockClient);
        final state = AppState.forTesting(
          apiService: api,
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '10',
            name: 'Wali Uji',
            identifier: '19800101',
            role: UserRole.waliKelas,
            className: 'XI RPL 1',
            email: 'wali@smk.test',
            avatarUrl: '',
          ),
        );

        // Select class 10 on dashboard first
        state.selectHomeroomClassroom(10);

        // Pull-to-refresh on WaliStudentsScreen calls fetchHomeroomStudentsData() with no classroomId
        await state.fetchHomeroomStudentsData();

        expect(capturedQueries, isNotEmpty);
        expect(capturedQueries.last.containsKey('classroom_id'), isFalse);
        expect(state.homeroomStudents.length, 2);
        expect(
          state.homeroomStudents.map((HomeroomStudent s) => s.classroomId).toSet(),
          {10, 20},
        );
      },
    );
  });

  group('Audit B9: Non-KBM/PKL schedule rendering in VerticalTimelineSchedule', () {
    testWidgets(
      'shows PKL badge and Bebas Jurnal instead of Belum Diisi when isKbmDisabled is true',
      (tester) async {
        const pklSchedule = TeachingSchedule(
          id: 'sch-pkl',
          day: 'Senin',
          startTime: '07:00',
          endTime: '08:30',
          subjectName: 'Pemrograman Web',
          className: 'XII RPL 1',
          roomName: 'Lab RPL 1',
          teacherName: 'Pak Budi',
          cycle: CycleType.putaran1,
          hasJournal: false,
          isKbmDisabled: true,
          kbmDisabledTitle: 'Kelas sedang mengikuti PKL.',
          kbmDisabledBadgeLabel: 'Sedang PKL',
        );

        var tappedFill = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: VerticalTimelineSchedule(
                  schedules: const [pklSchedule],
                  dayName: 'Senin',
                  cycleLabel: 'Putaran 1',
                  todayDayName: 'Senin',
                  isTeacher: true,
                  onActionTap: (_) => tappedFill = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Sedang PKL'), findsOneWidget);
        expect(find.text('Bebas Jurnal'), findsOneWidget);
        expect(find.text('Belum Diisi'), findsNothing);
        expect(find.text('Isi Jurnal'), findsNothing);
        expect(tappedFill, isFalse);
      },
    );
  });

  group('Audit B10: Profile phone handling and relative avatar URL resolution', () {
    test(
      'updateProfileOnServer omits dash placeholder and resolves relative profile_photo_url',
      () async {
        Map<String, dynamic>? sentBody;
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/profile') && request.method == 'PUT') {
            sentBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Profil diperbarui.',
                'data': {
                  'id': 5,
                  'full_name': 'Siti Aminah',
                  'username': 'siti',
                  'email': 'siti@smk.test',
                  'phone': null,
                  'role': 'Guru',
                  'profile_photo_url': '/storage/avatars/siti.jpg',
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': <String, dynamic>{}}),
            200,
          );
        });

        final api = ApiService(client: mockClient);
        final state = AppState.forTesting(
          apiService: api,
          tokenStorage: MemoryTokenStorage(),
          user: const UserProfile(
            id: '5',
            name: 'Siti Lama',
            identifier: '19880101',
            role: UserRole.guru,
            className: 'Guru Mapel',
            email: 'siti@smk.test',
            phone: '-',
            avatarUrl: '',
          ),
        );

        final res = await state.updateProfileOnServer(
          fullName: 'Siti Aminah',
          email: 'siti@smk.test',
        );

        expect(res.success, isTrue);
        expect(sentBody, isNotNull);
        expect(sentBody!.containsKey('phone'), isFalse);
        expect(state.currentUser.avatarUrl, startsWith('http'));
        expect(state.currentUser.avatarUrl, endsWith('/storage/avatars/siti.jpg'));
      },
    );

    testWidgets('ProfileScreen edit modal includes optional phone input', (
      tester,
    ) async {
      final state = AppState.forTesting(
        tokenStorage: MemoryTokenStorage(),
        user: const UserProfile(
          id: '5',
          name: 'Pak Joko',
          identifier: '19850101',
          role: UserRole.guru,
          className: 'Guru Mapel',
          email: 'joko@smk.test',
          phone: '08123456789',
          avatarUrl: '/storage/avatars/joko.png',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProfileScreen(
            state: state,
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final editTile = find.text('Ubah Profil & Data Diri');
      await tester.ensureVisible(editTile);
      await tester.tap(editTile);
      await tester.pumpAndSettle();

      expect(find.text('Nomor Telepon (Opsional)'), findsOneWidget);
      expect(find.text('08123456789'), findsOneWidget);
    });
  });

  group(
    'Audit B11: Today academic event sync for Guru/Wali/BK and notification routing hook',
    () {
      test(
        'fetchAcademicCalendarEvents populates todayEvent for Guru role',
        () async {
          final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
          final todayStr =
              '${nowWib.year}-${nowWib.month.toString().padLeft(2, '0')}-${nowWib.day.toString().padLeft(2, '0')}';

          var returnActiveEvent = true;
          final mockClient = MockClient((request) async {
            if (request.url.path.endsWith('/references/calendar-events')) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': returnActiveEvent
                      ? <Map<String, dynamic>>[
                          {
                            'id': 77,
                            'title': 'Penilaian Akhir Semester',
                            'category': 'ujian',
                            'category_label': 'Ujian Sekolah',
                            'is_holiday': false,
                            'disable_kbm': true,
                            'requires_attendance': true,
                            'start_date': todayStr,
                            'end_date': todayStr,
                            'is_configured': true,
                          },
                        ]
                      : <Map<String, dynamic>>[],
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({'success': true, 'data': <dynamic>[]}),
              200,
            );
          });

          final api = ApiService(client: mockClient);
          final state = AppState.forTesting(
            apiService: api,
            tokenStorage: MemoryTokenStorage(),
            user: const UserProfile(
              id: '8',
              name: 'Bu Rina',
              identifier: '19890101',
              role: UserRole.guru,
              className: 'Guru Mapel',
              email: 'rina@smk.test',
              avatarUrl: '',
            ),
          );

          // 1. Today matches an event in calendar
          await state.fetchAcademicCalendarEvents();
          expect(state.todayEvent.isConfigured, isTrue);
          expect(state.todayEvent.title, 'Penilaian Akhir Semester');
          expect(state.todayEvent.disableKbm, isTrue);

          // 2. No event today falls back to configured effective school day
          returnActiveEvent = false;
          await state.fetchAcademicCalendarEvents();
          expect(state.todayEvent.isConfigured, isTrue);
          expect(state.todayEvent.category, 'effective_day');
          expect(state.todayEvent.title, contains('Hari Sekolah Efektif'));
        },
      );

      test(
        'AppState supports onNavigateRequested hook for notification routing',
        () {
          final state = AppState.forTesting(
            tokenStorage: MemoryTokenStorage(),
            user: const UserProfile(
              id: '8',
              name: 'Bu Rina',
              identifier: '19890101',
              role: UserRole.guru,
              className: 'Guru Mapel',
              email: 'rina@smk.test',
              avatarUrl: '',
            ),
          );
          String? routed;
          state.onNavigateRequested = (String route) => routed = route;

          state.onNavigateRequested?.call('guru_journal_input');
          expect(routed, 'guru_journal_input');
        },
      );
    },
  );
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/guru/guru_journal_input_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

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

  const sampleSchedule = TeachingSchedule(
    id: '7',
    day: 'Senin',
    startTime: '07:15',
    endTime: '08:35',
    className: 'XII RPL 1',
    roomName: 'Lab RPL',
    subjectName: 'Pemrograman Mobile',
    teacherName: 'Budi Santoso, S.Kom',
    cycle: CycleType.putaran1,
    hasJournal: false,
    canFillOverride: true,
  );

  testWidgets('GuruJournalInputScreen menampilkan error state roster dan tombol retry yang memuat ulang siswa', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var rosterAttempts = 0;
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/teacher/schedules/7/students')) {
        rosterAttempts++;
        if (rosterAttempts == 1) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': false,
              'message': 'Server roster sementara sibuk',
            }),
            500,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'students': [
                <String, dynamic>{
                  'id': 10,
                  'full_name': 'Aisyah Spatie',
                  'identity_number': '0081234567',
                  'has_approved_leave': false,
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
      teachingSchedules: const [sampleSchedule],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => GuruJournalInputScreen(
            state: state,
            onBack: () {},
            onSuccess: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Gagal Memuat Daftar Siswa'), findsOneWidget);
    expect(find.text('Server roster sementara sibuk'), findsOneWidget);

    await tester.ensureVisible(find.text('Muat Ulang'));
    await tester.tap(find.text('Muat Ulang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(rosterAttempts, 2);
    expect(find.text('Aisyah Spatie'), findsOneWidget);
  });

  testWidgets('GuruJournalInputScreen menampilkan tombol muat ulang saat roster kosong tanpa overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var rosterAttempts = 0;
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/teacher/schedules/7/students')) {
        rosterAttempts++;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{'students': <dynamic>[]},
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
      teachingSchedules: const [sampleSchedule],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => GuruJournalInputScreen(
            state: state,
            onBack: () {},
            onSuccess: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Belum ada data siswa aktif untuk kelas pada jadwal ini.'), findsOneWidget);
    expect(find.text('Muat Ulang Daftar Siswa'), findsOneWidget);

    await tester.ensureVisible(find.text('Muat Ulang Daftar Siswa'));
    await tester.tap(find.text('Muat Ulang Daftar Siswa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(rosterAttempts, 2);
  });
}

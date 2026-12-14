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

  test('updateStudentPklJournal menyertakan key notes kosong agar catatan bisa dihapus', () async {
    Map<String, dynamic>? sentBody;
    final mockClient = MockClient((request) async {
      if (request.method == 'PUT' && request.url.path.endsWith('/student/pkl-journals/12')) {
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(<String, dynamic>{'success': true, 'message': 'OK', 'data': <String, dynamic>{}}),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final api = ApiService(client: mockClient);
    final res = await api.updateStudentPklJournal(
      id: '12',
      status: 'Hadir',
      workMode: 'WFO',
      activityDescription: 'Perbaikan modul laporan',
      notes: '',
    );

    expect(res.success, isTrue);
    expect(sentBody, isNotNull);
    expect(sentBody!.containsKey('notes'), isTrue);
    expect(sentBody!['notes'], '');
  });

  test('submitTeacherJournalData mengirim notes kosong tanpa substitusi strip (-)', () async {
    String? sentNotes;
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/teacher/journals')) {
        final match = RegExp(r'name="notes"\r?\n(?:[^\r\n]+\r?\n)*\r?\n([^\r\n]*)').firstMatch(request.body);
        sentNotes = match?.group(1);
        return http.Response(
          jsonEncode(<String, dynamic>{'success': true, 'message': 'OK', 'data': <String, dynamic>{'id': 88}}),
          201,
        );
      }
      return http.Response(
        jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{'data': <dynamic>[]}}),
        200,
      );
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
    );

    final res = await state.submitTeacherJournalData(
      scheduleId: '7',
      topic: 'Materi Tanpa Notes',
      notes: '',
      roster: [
        StudentAttendance(
          id: '10',
          studentId: 10,
          studentName: 'Andi Pratama',
          nisn: '0081234567',
          className: 'XII RPL 1',
          date: DateTime(2026, 12, 14),
          subject: 'Pemrograman Mobile',
          time: '07:15 - 08:35',
          teacherName: guruUser.name,
          status: AttendanceStatus.hadir,
        ),
      ],
    );

    expect(res.success, isTrue);
    expect(sentNotes, '');
    expect(sentNotes, isNot('-'));
  });

  testWidgets('GuruJournalInputScreen mode edit menyinkronkan topic & notes terbaru dari detail API', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/teacher/journals/42')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'id': 42,
              'schedule_id': 7,
              'date': '2026-12-14',
              'time_slot': '07:15 - 08:35 WIB',
              'subject_name': 'Pemrograman Mobile',
              'classroom_name': 'XII RPL 1',
              'room_name': 'Lab RPL',
              'cycle_type': 'Putaran 1',
              'teaching_material': 'Materi Terbaru Dari Server',
              'notes': 'Catatan terbaru dari web',
              'attendances': [
                <String, dynamic>{
                  'student_id': 10,
                  'student_name': 'Andi Pratama',
                  'identity_number': '0081234567',
                  'status': 'Hadir',
                },
              ],
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final staleJournal = TeachingJournal(
      id: '42',
      scheduleId: '7',
      date: DateTime(2026, 12, 14),
      timeSlot: '07:15 - 08:35 WIB',
      className: 'XII RPL 1',
      roomName: 'Lab RPL',
      subjectName: 'Pemrograman Mobile',
      teacherName: guruUser.name,
      topic: 'Materi Lama Cache',
      notes: 'Catatan lama',
      cycle: CycleType.putaran1,
      totalStudents: 1,
      presentCount: 1,
    );

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => GuruJournalInputScreen(
            state: state,
            editingJournal: staleJournal,
            onBack: () {},
            onSuccess: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Materi Terbaru Dari Server'), findsOneWidget);
    expect(find.text('Catatan terbaru dari web'), findsOneWidget);
  });
}

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:scp_mobile/models/models.dart';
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

  TeachingSchedule buildUnfilledSchedule() {
    return const TeachingSchedule(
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
  }

  test('submitTeacherJournalData memuat ulang /teacher/schedules dan tidak menimpa has_journal fresh dengan cache lama', () async {
    final calledPaths = <String>[];

    final mockClient = MockClient((request) async {
      calledPaths.add('${request.method} ${request.url.path}');

      if (request.method == 'POST' && request.url.path.endsWith('/teacher/journals')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'Jurnal berhasil disimpan',
            'data': <String, dynamic>{'id': 101},
          }),
          201,
        );
      }

      if (request.method == 'GET' && request.url.path.endsWith('/teacher/schedules')) {
        // Selesai lebih cepat daripada dashboard untuk menguji race condition
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'active_cycle': 'Putaran 1',
              'is_schedule_locked': false,
              'schedules': <String, dynamic>{
                'Senin': [
                  <String, dynamic>{
                    'id': 7,
                    'day_of_week': 'Senin',
                    'start_time': '07:15',
                    'end_time': '08:35',
                    'classroom_name': 'XII RPL 1',
                    'room_name': 'Lab RPL',
                    'subject_name': 'Pemrograman Mobile',
                    'cycle_type': 'Putaran 1',
                    'has_journal': true,
                    'can_fill': false,
                    'status': 'filled',
                    'status_label': 'Sudah Diisi',
                  },
                ],
              },
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path.endsWith('/teacher/dashboard')) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'active_cycle': 'Putaran 1',
              'is_schedule_locked': false,
              'today_schedules': [
                <String, dynamic>{
                  'id': 7,
                  'day_of_week': 'Senin',
                  'start_time': '07:15',
                  'end_time': '08:35',
                  'classroom_name': 'XII RPL 1',
                  'room_name': 'Lab RPL',
                  'subject_name': 'Pemrograman Mobile',
                  'cycle_type': 'Putaran 1',
                  'has_journal': true,
                  'can_fill': false,
                  'status': 'filled',
                  'status_label': 'Sudah Diisi',
                },
              ],
              'pending_journals': <dynamic>[],
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path.endsWith('/teacher/journals')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{'data': <dynamic>[]},
          }),
          200,
        );
      }

      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
      teachingSchedules: [buildUnfilledSchedule()],
    );

    final res = await state.submitTeacherJournalData(
      scheduleId: '7',
      topic: 'Integrasi State Management',
      notes: 'Semua siswa hadir',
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
    expect(calledPaths.any((p) => p.endsWith('GET /api/teacher/schedules') || p.endsWith('/teacher/schedules')), isTrue);
    expect(state.teachingSchedules, hasLength(1));
    expect(state.teachingSchedules.first.hasJournal, isTrue);
    expect(state.todaySchedules.first.hasJournal, isTrue);
  });

  test('updateTeacherJournalData juga memuat ulang /teacher/schedules', () async {
    final calledPaths = <String>[];

    final mockClient = MockClient((request) async {
      calledPaths.add('${request.method} ${request.url.path}');

      if (request.method == 'PUT' && request.url.path.endsWith('/teacher/journals/101')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'Jurnal diperbarui',
            'data': <String, dynamic>{
              'id': 101,
              'schedule_id': 7,
              'date': '2026-12-14',
              'time_slot': '07:15 - 08:35 WIB',
              'subject_name': 'Pemrograman Mobile',
              'classroom_name': 'XII RPL 1',
              'room_name': 'Lab RPL',
              'cycle_type': 'Putaran 1',
              'teaching_material': 'Materi Revisi',
              'notes': 'Catatan revisi',
              'attendance_count': 1,
              'present_count': 1,
              'permission_count': 0,
              'sick_count': 0,
              'absent_count': 0,
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path.endsWith('/teacher/schedules')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'active_cycle': 'Putaran 1',
              'is_schedule_locked': false,
              'schedules': <String, dynamic>{
                'Senin': [
                  <String, dynamic>{
                    'id': 7,
                    'day_of_week': 'Senin',
                    'start_time': '07:15',
                    'end_time': '08:35',
                    'classroom_name': 'XII RPL 1',
                    'room_name': 'Lab RPL',
                    'subject_name': 'Pemrograman Mobile',
                    'cycle_type': 'Putaran 1',
                    'has_journal': true,
                    'can_fill': false,
                    'status': 'filled',
                    'status_label': 'Sudah Diisi',
                  },
                ],
              },
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path.endsWith('/teacher/dashboard')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'active_cycle': 'Putaran 1',
              'is_schedule_locked': false,
              'today_schedules': <dynamic>[],
              'pending_journals': <dynamic>[],
            },
          }),
          200,
        );
      }

      return http.Response(
        jsonEncode(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <String, dynamic>{'data': <dynamic>[]},
        }),
        200,
      );
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
      teachingSchedules: [buildUnfilledSchedule()],
    );

    final res = await state.updateTeacherJournalData(
      journalId: '101',
      topic: 'Materi Revisi',
      notes: 'Catatan revisi',
      roster: const [],
    );

    expect(res.success, isTrue);
    expect(calledPaths.any((p) => p.endsWith('/teacher/schedules')), isTrue);
    expect(state.teachingSchedules.first.hasJournal, isTrue);
  });
}

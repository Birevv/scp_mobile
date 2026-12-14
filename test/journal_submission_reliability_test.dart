import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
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

  test('AppState.formatWibDate selalu mengonversi waktu ke kalender Asia/Jakarta (UTC+7)', () {
    // 2026-12-13 18:30 UTC == 2026-12-14 01:30 WIB
    expect(AppState.formatWibDate(DateTime.utc(2026, 12, 13, 18, 30)), '2026-12-14');
    // 2026-12-13 16:59 UTC == 2026-12-13 23:59 WIB
    expect(AppState.formatWibDate(DateTime.utc(2026, 12, 13, 16, 59)), '2026-12-13');
  });

  test('submitTeacherJournalData mengirim tanggal WIB (Asia/Jakarta) bukan tanggal UTC perangkat', () async {
    String? sentDate;

    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/teacher/journals')) {
        final match = RegExp(r'name="date"\r?\n\r?\n([^\r\n]+)').firstMatch(request.body);
        sentDate = match?.group(1);
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{'id': 55},
          }),
          201,
        );
      }
      return http.Response(
        jsonEncode(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'data': <dynamic>[]},
        }),
        200,
      );
    });

    final state = AppState.forTesting(
      user: guruUser,
      apiService: ApiService(client: mockClient),
    );

    final res = await state.submitTeacherJournalData(
      scheduleId: '7',
      topic: 'Materi WIB',
      notes: 'Catatan',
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
      submittedAt: DateTime.utc(2026, 12, 13, 18, 30),
    );

    expect(res.success, isTrue);
    expect(sentDate, '2026-12-14');
  });

  test('ApiService.postMultipart mengembalikan pesan khusus saat upload timeout', () async {
    final mockClient = MockClient.streaming((request, bodyStream) async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      throw TimeoutException('slow');
    });

    final api = ApiService(client: mockClient);
    final res = await api.postMultipart(
      '/teacher/journals',
      fields: const {'teaching_material': 'Test'},
      fileField: 'activity_photo',
      fileBytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'photo.jpg',
      timeout: const Duration(milliseconds: 20),
    );

    expect(res.success, isFalse);
    expect(res.isNetworkError, isTrue);
    expect(res.message.toLowerCase(), contains('waktu unggah'));
  });

  test('ApiService.postMultipart mengembalikan pesan file tidak terbaca saat path foto tidak ditemukan', () async {
    final mockClient = MockClient((request) async => http.Response('{}', 200));
    final api = ApiService(client: mockClient);

    final res = await api.postMultipart(
      '/teacher/journals',
      fields: const {'teaching_material': 'Test'},
      fileField: 'activity_photo',
      filePath: 'non_existent_folder_xyz/missing_photo.jpg',
    );

    expect(res.success, isFalse);
    expect(res.message.toLowerCase(), contains('file foto tidak dapat dibaca'));
  });
}

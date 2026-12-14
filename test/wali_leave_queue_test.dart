import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/wali/wali_leave_queue_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  const waliUser = UserProfile(
    id: '20',
    name: 'Ibu Sari, S.Pd',
    identifier: '198702022011012001',
    role: UserRole.waliKelas,
    roleBadge: 'Wali Kelas',
    className: 'XI TKJ 2',
    email: 'sari@smkn1bantul.sch.id',
    avatarUrl: '',
  );

  const bkUser = UserProfile(
    id: '21',
    name: 'Pak Hendra, S.Psi',
    identifier: '198605052010011005',
    role: UserRole.guruBk,
    roleBadge: 'Guru BK',
    className: 'Semua Kelas Binaan',
    email: 'hendra@smkn1bantul.sch.id',
    avatarUrl: '',
  );

  final sampleLeaves = [
    LeaveRequest(
      id: '1',
      studentName: 'Nadia Putri',
      nisn: '00810001',
      className: 'XI TKJ 2',
      startDate: DateTime(2026, 12, 14),
      endDate: DateTime(2026, 12, 14),
      type: LeaveType.sakit,
      reason: 'Demam',
      status: LeaveStatus.pending,
      submittedAt: DateTime(2026, 12, 14, 7, 0),
    ),
    LeaveRequest(
      id: '2',
      studentName: 'Raka Pratama',
      nisn: '00810002',
      className: 'XII RPL 2',
      startDate: DateTime(2026, 12, 14),
      endDate: DateTime(2026, 12, 15),
      type: LeaveType.izin,
      reason: 'Acara keluarga',
      status: LeaveStatus.pending,
      submittedAt: DateTime(2026, 12, 14, 7, 15),
    ),
  ];

  testWidgets('WaliLeaveQueueScreen menampilkan subtitle dinamis Wali Kelas, mendukung pencarian, dan tanpa overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState.forTesting(
      user: waliUser,
      leaveRequests: sampleLeaves,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => WaliLeaveQueueScreen(
            state: state,
            onSelectDetail: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Wali Kelas XI TKJ 2 • Antrean Surat'), findsOneWidget);
    expect(find.text('Wali Kelas XII RPL 1 • Antrean Surat'), findsNothing);
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('Raka Pratama'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);

    // Cari berdasarkan nama siswa
    await tester.enterText(find.byType(TextField), 'Nadia');
    await tester.pumpAndSettle();
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('Raka Pratama'), findsNothing);
  });

  testWidgets('WaliLeaveQueueScreen menampilkan subtitle dinamis Guru BK dan error/retry state saat gagal memuat', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var attempts = 0;
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/homeroom/leave-requests')) {
        attempts++;
        if (attempts == 1) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': false,
              'message': 'Koneksi server izin terputus',
            }),
            500,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'leave_requests': <String, dynamic>{
                'data': [
                  <String, dynamic>{
                    'id': 1,
                    'student_name': 'Nadia Putri',
                    'identity_number': '00810001',
                    'classroom': 'XII RPL 1',
                    'reason_type': 'Sakit',
                    'start_date': '2026-12-14',
                    'end_date': '2026-12-14',
                    'description': 'Demam',
                    'status': 'Pending',
                    'created_at': '2026-12-14 07:00:00',
                  },
                ],
              },
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: bkUser,
      apiService: ApiService(client: mockClient),
      classrooms: const [
        ReferenceOption(id: 1, name: 'XII RPL 1'),
        ReferenceOption(id: 2, name: 'XII RPL 2'),
      ],
    );

    await state.fetchHomeroomLeavesData();

    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: state,
          builder: (_, _) => WaliLeaveQueueScreen(
            state: state,
            onSelectDetail: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guru BK • 2 Kelas Binaan'), findsOneWidget);
    expect(find.text('Gagal Memuat Pengajuan Izin'), findsOneWidget);
    expect(find.text('Koneksi server izin terputus'), findsOneWidget);

    await tester.ensureVisible(find.text('Muat Ulang'));
    await tester.tap(find.text('Muat Ulang'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Nadia Putri'), findsOneWidget);
  });
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/screens/wali/wali_leave_detail_screen.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/state/app_state.dart';
import 'package:scp_mobile/widgets/cards/on_demand_photo_card.dart';

void main() {
  const waliUser = UserProfile(
    id: '20',
    name: 'Ibu Sari, S.Pd',
    identifier: '198702022011012001',
    role: UserRole.waliKelas,
    roleBadge: 'Wali Kelas',
    className: 'XII RPL 1',
    email: 'sari@smkn1bantul.sch.id',
    avatarUrl: '',
  );

  testWidgets('WaliLeaveDetailScreen menampilkan OnDemandPhotoCard, kontak asli, leave_time, verified_by tanpa data dummy', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/homeroom/leave-requests/1')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <String, dynamic>{
              'id': 1,
              'student': <String, dynamic>{
                'full_name': 'Nadia Putri',
                'identity_number': '00810001',
                'classroom': 'XII RPL 1',
                'phone': '081299998888',
              },
              'leave_info': <String, dynamic>{
                'reason_type': 'Pulang Cepat',
                'start_date': '2026-12-14',
                'end_date': '2026-12-14',
                'leave_time': '09:30',
                'description': 'Kontrol dokter gigi',
                'attachment_url': '/storage/leave_attachments/surat_1.jpg',
                'status': 'Approved',
                'rejection_note': null,
                'verified_by': 'Ibu Sari, S.Pd',
              },
              'submitted_at': '2026-12-14 07:00:00',
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
    });

    final state = AppState.forTesting(
      user: waliUser,
      apiService: ApiService(client: mockClient),
    );

    final initialReq = LeaveRequest(
      id: '1',
      studentName: 'Nadia Putri',
      nisn: '00810001',
      className: 'XII RPL 1',
      startDate: DateTime(2026, 12, 14),
      endDate: DateTime(2026, 12, 14),
      type: LeaveType.pulangCepat,
      reason: 'Kontrol dokter gigi',
      status: LeaveStatus.pending,
      submittedAt: DateTime(2026, 12, 14, 7, 0),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WaliLeaveDetailScreen(
          state: state,
          request: initialReq,
          onBack: () {},
          onCompleted: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tidak boleh ada dummy phone / WhatsApp / PDF palsu
    expect(find.textContaining('+62 812-3456-7890'), findsNothing);
    expect(find.text('WhatsApp Ortu'), findsNothing);
    expect(find.text('Surat_Keterangan_Dokter.pdf'), findsNothing);

    // Data asli tampil
    expect(find.text('Kontak: 081299998888'), findsOneWidget);
    expect(find.text('Salin'), findsOneWidget);
    expect(find.text('09:30 WIB'), findsOneWidget);
    expect(find.text('Diverifikasi oleh: Ibu Sari, S.Pd'), findsOneWidget);
    expect(find.byType(OnDemandPhotoCard), findsOneWidget);
  });

  testWidgets('WaliLeaveDetailScreen menampilkan status kosong jujur saat tidak ada lampiran & kontak', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <String, dynamic>{
            'id': 2,
            'student': <String, dynamic>{
              'full_name': 'Raka Pratama',
              'identity_number': '00810002',
              'classroom': 'XII RPL 1',
              'phone': null,
            },
            'leave_info': <String, dynamic>{
              'reason_type': 'Izin',
              'start_date': '2026-12-14',
              'end_date': '2026-12-14',
              'leave_time': null,
              'description': 'Acara keluarga',
              'attachment_url': null,
              'status': 'Pending',
              'rejection_note': null,
              'verified_by': null,
            },
            'submitted_at': '2026-12-14 07:00:00',
          },
        }),
        200,
      );
    });

    final state = AppState.forTesting(
      user: waliUser,
      apiService: ApiService(client: mockClient),
    );

    final initialReq = LeaveRequest(
      id: '2',
      studentName: 'Raka Pratama',
      nisn: '00810002',
      className: 'XII RPL 1',
      startDate: DateTime(2026, 12, 14),
      endDate: DateTime(2026, 12, 14),
      type: LeaveType.izin,
      reason: 'Acara keluarga',
      status: LeaveStatus.pending,
      submittedAt: DateTime(2026, 12, 14, 7, 0),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WaliLeaveDetailScreen(
          state: state,
          request: initialReq,
          onBack: () {},
          onCompleted: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnDemandPhotoCard), findsNothing);
    expect(find.text('Tidak ada lampiran bukti foto pada pengajuan ini.'), findsOneWidget);
    expect(find.text('Salin'), findsNothing);
    expect(find.textContaining('+62 812-3456-7890'), findsNothing);
  });
}

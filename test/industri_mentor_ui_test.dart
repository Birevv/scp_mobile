import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scp_mobile/main.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/services/token_storage_service.dart';
import 'package:scp_mobile/state/app_state.dart';

void main() {
  test('UserRole.fromApiRole maps Pembimbing Industri as mobile-supported', () {
    final role = UserRole.fromApiRole('Pembimbing Industri');
    expect(role, UserRole.pembimbingIndustri);
    expect(role.isMobileSupported, isTrue);
    expect(role.isIndustryMentor, isTrue);
  });

  testWidgets(
    'Pembimbing Industri navigates dashboard, journal validation, students, and assessment',
    (tester) async {
      String? lastValidatedStatus;
      Map<String, dynamic>? savedAssessmentPayload;

      final mockClient = MockClient((request) async {
        final path = request.url.path;

        if (path.endsWith('/me')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'id': 99,
                'full_name': 'Budi Santoso',
                'identity_number': 'DUDI-001',
                'username': 'dudi_budi',
                'email': 'budi@ptmaju.id',
                'role': 'Pembimbing Industri',
                'role_badge': 'Pembimbing Industri',
                'classroom': 'PT Maju Teknologi',
              },
            }),
            200,
          );
        }

        if (path.endsWith('/industry/dashboard')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'dudis': [
                  {
                    'id': 10,
                    'code': 'DUDI-01',
                    'name': 'PT Maju Teknologi',
                    'address': 'Jl. Bantul KM 5, Yogyakarta',
                    'contact_person': 'Budi Santoso',
                    'is_active': true,
                  },
                ],
                'summary': {
                  'total_students': 2,
                  'pending_journals': 1,
                  'approved_journals': 4,
                  'rejected_journals': 0,
                  'today_submitted_count': 1,
                  'today_hadir': 1,
                  'today_izin': 0,
                  'today_sakit': 0,
                  'assessed_students': 0,
                  'unassessed_students': 2,
                },
                'recent_pending_journals': [
                  {
                    'id': 501,
                    'student_id': 11,
                    'student_name': 'Rani Pratama',
                    'classroom_name': 'XII RPL 1',
                    'date': '2026-12-17',
                    'date_formatted': '17 Des 2026',
                    'status': 'Hadir',
                    'work_mode': 'WFO',
                    'validation_status': 'pending',
                    'workplace_name': 'PT Maju Teknologi',
                    'activity_description': 'Membuat endpoint API modul PKL.',
                    'activity_photo_urls': <String>[],
                  },
                ],
                'current_date_label': 'Kamis, 17 Desember 2026',
              },
            }),
            200,
          );
        }

        if (path.endsWith('/industry/journals') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'data': [
                  {
                    'id': 501,
                    'student_id': 11,
                    'student_name': 'Rani Pratama',
                    'classroom_name': 'XII RPL 1',
                    'date': '2026-12-17',
                    'date_formatted': '17 Des 2026',
                    'status': 'Hadir',
                    'work_mode': 'WFO',
                    'validation_status': lastValidatedStatus ?? 'pending',
                    'workplace_name': 'PT Maju Teknologi',
                    'activity_description': 'Membuat endpoint API modul PKL.',
                    'activity_photo_urls': <String>[],
                  },
                ],
                'meta': {
                  'current_page': 1,
                  'last_page': 1,
                  'per_page': 15,
                  'total': 1,
                },
              },
            }),
            200,
          );
        }

        if (path.endsWith('/industry/journals/501/validate') &&
            request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          lastValidatedStatus = body['validation_status']?.toString();
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Jurnal siswa PKL berhasil disetujui.',
              'data': {
                'id': 501,
                'student_id': 11,
                'student_name': 'Rani Pratama',
                'classroom_name': 'XII RPL 1',
                'date': '2026-12-17',
                'date_formatted': '17 Des 2026',
                'status': 'Hadir',
                'work_mode': 'WFO',
                'validation_status': lastValidatedStatus ?? 'approved',
                'workplace_name': 'PT Maju Teknologi',
                'activity_description': 'Membuat endpoint API modul PKL.',
                'activity_photo_urls': <String>[],
              },
            }),
            200,
          );
        }

        if (path.endsWith('/industry/placements') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': [
                {
                  'id': 77,
                  'student_id': 11,
                  'student_name': 'Rani Pratama',
                  'student_identifier': '0081234567',
                  'classroom_name': 'XII RPL 1',
                  'dudi_id': 10,
                  'dudi_name': 'PT Maju Teknologi',
                  'supervisor_teacher_name': 'Dra. Siti Aminah',
                  'start_date': '2026-07-01',
                  'end_date': '2026-12-31',
                  'status': 'Aktif',
                  'journal_stats': {
                    'total': 5,
                    'hadir': 5,
                    'izin': 0,
                    'sakit': 0,
                    'pending': 1,
                  },
                  'assessment': null,
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/industry/placements/77/assessment') &&
            request.method == 'PUT') {
          savedAssessmentPayload =
              jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Penilaian Raport PKL berhasil disimpan.',
              'data': {
                'id': 301,
                'pkl_placement_id': 77,
                'instructor_name': 'Budi Santoso',
                'discipline_score': 85,
                'teamwork_score': 85,
                'initiative_score': 85,
                'responsibility_score': 85,
                'technical_score': 85,
                'final_score': 85.0,
                'predicate': 'Kompeten',
              },
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({'status': 'success', 'data': <dynamic>[]}),
          200,
        );
      });

      final tokenStorage = MemoryTokenStorage(initialToken: 'test-token');
      final apiService = ApiService(
        baseUrl: 'http://localhost:8000/api',
        client: mockClient,
      );
      final appState = AppState(
        apiService: apiService,
        tokenStorage: tokenStorage,
        autoStartScheduleMonitoring: false,
      );

      await tester.pumpWidget(
        ScpApp(
          appState: appState,
          splashDuration: const Duration(milliseconds: 50),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // 1. Lands on IndustriDashboardScreen (not UnsupportedRoleScreen)
      expect(find.text('Kehadiran PKL Hari Ini'), findsOneWidget);
      expect(find.text('1 Jurnal Menunggu Validasi'), findsOneWidget);
      expect(find.text('PT Maju Teknologi'), findsWidgets);

      // 2. Bottom nav has 4 tabs for Pembimbing Industri
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Jurnal'), findsOneWidget);
      expect(find.text('Siswa PKL'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // 3. Open Jurnal tab & approve a pending journal
      await tester.tap(find.text('Jurnal'));
      await tester.pumpAndSettle();
      expect(find.text('Validasi Jurnal PKL'), findsOneWidget);
      expect(find.text('Rani Pratama'), findsOneWidget);

      await tester.tap(find.text('Setujui').first);
      await tester.pumpAndSettle();
      expect(find.text('Setujui Jurnal PKL?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Setujui'),
        ),
      );
      await tester.pumpAndSettle();
      expect(lastValidatedStatus, 'approved');

      // 4. Open Siswa PKL tab & open Raport PKL assessment form
      await tester.tap(find.text('Siswa PKL'));
      await tester.pumpAndSettle();
      expect(find.text('Siswa PKL & Raport'), findsOneWidget);
      expect(find.text('Input Nilai Raport PKL'), findsOneWidget);

      await tester.tap(find.text('Input Nilai Raport PKL'));
      await tester.pumpAndSettle();
      // Wait for previous SnackBar to dismiss so bottom CTA is unobstructed
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Penilaian Raport PKL'), findsOneWidget);
      expect(find.text('85.00'), findsOneWidget);
      expect(find.text('Kompeten'), findsWidgets);

      await tester.tap(find.text('Simpan Penilaian Raport PKL'));
      await tester.pumpAndSettle();
      expect(savedAssessmentPayload, isNotNull);
      expect(savedAssessmentPayload!['discipline_score'], 85);
    },
  );
}

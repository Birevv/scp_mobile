import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scp_mobile/models/models.dart';
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/widgets/cards/on_demand_photo_card.dart';

void main() {
  test('Models parse multi-photo arrays and preserve single-photo fallback', () {
    final pkl = PklJournal.fromJson({
      'id': 1,
      'date': '2026-12-16',
      'status': 'Hadir',
      'activity_description': 'Praktik jaringan',
      'activity_photo_url': 'https://example.test/storage/pkl_journal_photos/1.jpg',
      'activity_photo_urls': [
        'https://example.test/storage/pkl_journal_photos/1.jpg',
        'https://example.test/storage/pkl_journal_photos/2.jpg',
        'https://example.test/storage/pkl_journal_photos/3.jpg',
      ],
    });
    expect(pkl.allPhotoUrls.length, 3);
    expect(pkl.photoUrl, 'https://example.test/storage/pkl_journal_photos/1.jpg');

    final journal = TeachingJournal.fromJson({
      'id': 2,
      'schedule_id': 10,
      'date': '2026-12-16',
      'teaching_material': 'Basis Data',
      'activity_photo_urls': [
        'https://example.test/storage/journal_photos/a.jpg',
        'https://example.test/storage/journal_photos/b.jpg',
      ],
    });
    expect(journal.allPhotoUrls.length, 2);
    expect(journal.photoUrl, 'https://example.test/storage/journal_photos/a.jpg');

    final leave = LeaveRequest.fromJson({
      'id': 3,
      'student_name': 'Siti',
      'reason_type': 'Sakit',
      'start_date': '2026-12-16',
      'end_date': '2026-12-16',
      'description': 'Demam',
      'attachment_urls': [
        'https://example.test/storage/leave_attachments/doc1.jpg',
        'https://example.test/storage/leave_attachments/doc2.jpg',
      ],
    });
    expect(leave.allDocumentUrls.length, 2);
    expect(
      leave.documentPath,
      'https://example.test/storage/leave_attachments/doc1.jpg',
    );
  });

  test('ApiService sends indexed multipart fields for up to 5 photos', () async {
    String? capturedBody;
    final mockClient = MockClient((request) async {
      capturedBody = latin1.decode(request.bodyBytes);
      return http.Response(
        jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
        201,
      );
    });

    final api = ApiService(client: mockClient);
    final files = List.generate(
      5,
      (i) => PhotoUploadFile(
        bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, i]),
        fileName: 'photo_$i.jpg',
      ),
    );

    final res = await api.storeStudentPklJournal(
      date: '2026-12-16',
      status: 'Hadir',
      workMode: 'WFO',
      workplaceName: 'PT Maju',
      activityDescription: 'Dokumentasi 5 foto',
      photos: files,
    );

    expect(res.success, isTrue);
    expect(capturedBody, contains('activity_photos[0]'));
    expect(capturedBody, contains('activity_photos[4]'));
  });

  testWidgets('OnDemandPhotoGallery renders tabs for multiple photos without auto-downloading', (tester) async {
    var downloadCalls = 0;
    final mockClient = MockClient((request) async {
      downloadCalls++;
      return http.Response.bytes([1, 2, 3], 200);
    });

    final api = ApiService(client: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnDemandPhotoGallery(
            apiService: api,
            photoUrls: const [
              'https://example.test/storage/pkl_journal_photos/1.jpg',
              'https://example.test/storage/pkl_journal_photos/2.jpg',
              'https://example.test/storage/pkl_journal_photos/3.jpg',
            ],
            title: 'Bukti Foto PKL',
            compact: true,
          ),
        ),
      ),
    );

    expect(find.text('Foto 1'), findsOneWidget);
    expect(find.text('Foto 2'), findsOneWidget);
    expect(find.text('Foto 3'), findsOneWidget);
    expect(downloadCalls, 0);
  });
}

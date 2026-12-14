import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:scp_mobile/services/api_service.dart';
import 'package:scp_mobile/services/location_service.dart';
import 'package:scp_mobile/services/photo_watermark_service.dart';
import 'package:scp_mobile/widgets/cards/on_demand_photo_card.dart';

Uint8List _createSamplePngBytes() {
  final sample = img.Image(width: 320, height: 240);
  img.fill(sample, color: img.ColorRgba8(30, 58, 138, 255));
  return Uint8List.fromList(img.encodePng(sample));
}

void main() {
  test('GpsLocationData formats coordinates and status texts cleanly', () {
    const ready = GpsLocationData(
      status: GpsFetchStatus.ready,
      latitude: -7.880584,
      longitude: 110.326212,
      accuracy: 14.4,
      address: 'Bantul, Daerah Istimewa Yogyakarta',
    );
    expect(ready.hasCoordinates, isTrue);
    expect(ready.primaryText, 'Lokasi: Bantul, Daerah Istimewa Yogyakarta');
    expect(ready.formattedCoordinates, 'Koordinat: -7.880584, 110.326212 (±14m)');

    const denied = GpsLocationData(status: GpsFetchStatus.denied);
    expect(denied.hasCoordinates, isFalse);
    expect(denied.formattedCoordinates, isNull);
    expect(denied.primaryText, contains('Izin lokasi ditolak'));
  });

  test('PhotoWatermarkService produces valid JPEG bytes with timestamp and location', () async {
    final sourceBytes = _createSamplePngBytes();
    const location = GpsLocationData(
      status: GpsFetchStatus.ready,
      latitude: -7.880584,
      longitude: 110.326212,
      accuracy: 12.0,
      address: 'Jl. Parangtritis, Bantul, Daerah Istimewa Yogyakarta',
    );

    final result = await PhotoWatermarkService.applyWatermark(
      sourceBytes: sourceBytes,
      location: location,
      capturedAt: DateTime.utc(2026, 12, 13, 15, 0, 0),
      filePrefix: 'pkl_test',
    );

    expect(result.bytes.length, greaterThan(100));
    // JPEG SOI marker: 0xFF 0xD8
    expect(result.bytes[0], 0xFF);
    expect(result.bytes[1], 0xD8);
    expect(result.fileName, startsWith('pkl_test_'));
    expect(result.fileName, endsWith('.jpg'));
    expect(result.timestampLabel, contains('22:00:00 WIB'));
    expect(result.locationSummary, contains('Bantul'));
  });

  testWidgets('OnDemandPhotoCard makes 0 HTTP requests until Download button is tapped', (tester) async {
    var downloadRequests = 0;
    final samplePng = _createSamplePngBytes();

    final mockClient = MockClient((request) async {
      downloadRequests++;
      return http.Response.bytes(samplePng, 200);
    });

    final apiService = ApiService(
      baseUrl: 'https://example.test/api',
      client: mockClient,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnDemandPhotoCard(
            apiService: apiService,
            rawPhotoUrl: '/storage/pkl_journal_photos/sample.jpg',
            title: 'Bukti Foto PKL',
          ),
        ),
      ),
    );

    // 1. Initial render: 0 HTTP image downloads, only button shown
    expect(downloadRequests, 0);
    expect(find.text('Download & Tampilkan Foto'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    // 2. Tap button -> downloads image once and displays it
    await tester.tap(find.text('Download & Tampilkan Foto'));
    await tester.pumpAndSettle();

    expect(downloadRequests, 1);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Sembunyikan'), findsOneWidget);

    // 3. Hide -> image removed; re-open reuses cached bytes (no second HTTP request)
    await tester.tap(find.text('Sembunyikan'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.text('Download & Tampilkan Foto'));
    await tester.pumpAndSettle();
    expect(downloadRequests, 1);
    expect(find.byType(Image), findsOneWidget);
  });

  test(
    'ApiService.resolveMediaUrl upgrades http to https for same backend host',
    () {
      final apiService = ApiService(baseUrl: 'https://progreskelas.my.id/api');

      expect(
        apiService.resolveMediaUrl(
          'http://progreskelas.my.id/storage/pkl_journal_photos/foto.jpg',
        ),
        'https://progreskelas.my.id/storage/pkl_journal_photos/foto.jpg',
      );
    },
  );

  test(
    'ApiService.downloadMedia uses authenticated /api/media endpoint first and falls back on 404',
    () async {
      final requestedUrls = <String>[];
      final authHeaders = <String?>[];
      final samplePng = _createSamplePngBytes();

      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());
        authHeaders.add(request.headers['Authorization']);
        if (request.url.path == '/api/media/pkl_journal_photos/test.jpg') {
          return http.Response.bytes(
            samplePng,
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiService = ApiService(
        baseUrl: 'https://progreskelas.my.id/api',
        client: mockClient,
      );
      apiService.setAuthToken('sanctum-token-xyz');

      final res = await apiService.downloadMedia(
        'https://progreskelas.my.id/storage/pkl_journal_photos/test.jpg',
      );

      expect(res.isSuccess, isTrue);
      expect(requestedUrls, [
        'https://progreskelas.my.id/api/media/pkl_journal_photos/test.jpg',
      ]);
      expect(authHeaders, ['Bearer sanctum-token-xyz']);
    },
  );

  test(
    'ApiService.downloadMedia rejects HTML 200 responses and falls back cleanly',
    () async {
      final requestedUrls = <String>[];
      final samplePng = _createSamplePngBytes();

      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());
        if (request.url.path.startsWith('/api/media/')) {
          return http.Response('Not Found', 404);
        }
        if (request.url.path == '/storage/pkl_journal_photos/fallback.jpg') {
          return http.Response.bytes(
            samplePng,
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        return http.Response(
          '<html><body>Error</body></html>',
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      });

      final apiService = ApiService(
        baseUrl: 'https://progreskelas.my.id/api',
        client: mockClient,
      );
      apiService.setAuthToken('sanctum-token-xyz');

      final fallbackRes = await apiService.downloadMedia(
        '/storage/pkl_journal_photos/fallback.jpg',
      );
      expect(fallbackRes.isSuccess, isTrue);
      expect(requestedUrls, [
        'https://progreskelas.my.id/api/media/pkl_journal_photos/fallback.jpg',
        'https://progreskelas.my.id/storage/pkl_journal_photos/fallback.jpg',
      ]);

      final htmlRes = await apiService.downloadMedia(
        '/storage/pkl_journal_photos/html_error.jpg',
      );
      expect(htmlRes.isSuccess, isFalse);
      expect(htmlRes.bytes, isNull);
    },
  );
}

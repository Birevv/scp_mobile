import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'location_service.dart';

class _JpegEncodePayload {
  final Uint8List rgbaBytes;
  final int width;
  final int height;
  final int quality;

  const _JpegEncodePayload({
    required this.rgbaBytes,
    required this.width,
    required this.height,
    required this.quality,
  });
}

Uint8List _encodeRgbaToJpeg(_JpegEncodePayload payload) {
  final rawImage = img.Image.fromBytes(
    width: payload.width,
    height: payload.height,
    bytes: payload.rgbaBytes.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodeJpg(rawImage, quality: payload.quality));
}

class WatermarkedPhotoResult {
  final Uint8List bytes;
  final String fileName;
  final String timestampLabel;
  final String? locationSummary;

  const WatermarkedPhotoResult({
    required this.bytes,
    required this.fileName,
    required this.timestampLabel,
    this.locationSummary,
  });
}

class PhotoWatermarkService {
  /// Format timestamp WIB yang konsisten dengan komponen web SCP SMK.
  static String formatWibTimestamp(DateTime dateTime) {
    final wib = dateTime.toUtc().add(const Duration(hours: 7));
    try {
      return '${DateFormat('dd MMM yyyy HH:mm:ss', 'id_ID').format(wib)} WIB';
    } catch (_) {
      return '${DateFormat('dd MMM yyyy HH:mm:ss').format(wib)} WIB';
    }
  }

  /// Menerapkan watermark 3-4 baris (judul, waktu WIB, lokasi, koordinat) menggunakan
  /// native dart:ui Canvas lalu mengompres hasil ke JPEG 88% di background Isolate.
  static Future<WatermarkedPhotoResult> applyWatermark({
    required Uint8List sourceBytes,
    required GpsLocationData location,
    String title = 'SCP SMK - BUKTI REALTIME',
    DateTime? capturedAt,
    String filePrefix = 'scp_realtime',
  }) async {
    final now = capturedAt ?? DateTime.now();
    final timestampLabel = formatWibTimestamp(now);
    final coordsLine =
        location.formattedCoordinates ?? 'GPS: Lokasi tidak tersedia';
    final addressText = (location.address != null &&
            location.address!.trim().isNotEmpty)
        ? 'Lokasi: ${location.address!.trim()}'
        : null;

    final codec = await ui.instantiateImageCodec(sourceBytes);
    final frame = await codec.getNextFrame();
    final sourceImage = frame.image;
    final width = sourceImage.width;
    final height = sourceImage.height;

    try {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(
        recorder,
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      );

      canvas.drawImage(sourceImage, ui.Offset.zero, ui.Paint());

      final baseFont = math.max(14.0, (height * 0.024).roundToDouble());
      final subFont = math.max(12.0, (baseFont * 0.84).roundToDouble());
      final padX = math.max(16.0, (width * 0.02).roundToDouble());
      final padY = math.max(12.0, (baseFont * 0.72).roundToDouble());
      final gap = math.max(4.0, (baseFont * 0.25).roundToDouble());
      final maxTextWidth = math.max(140.0, width - (padX * 2));

      TextPainter buildPainter(
        String text,
        TextStyle style, {
        int maxLines = 1,
      }) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: ui.TextDirection.ltr,
          maxLines: maxLines,
          ellipsis: '...',
        );
        painter.layout(maxWidth: maxTextWidth);
        return painter;
      }

      final titlePainter = buildPainter(
        title,
        TextStyle(
          color: Colors.white,
          fontSize: baseFont,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      );

      final timePainter = buildPainter(
        timestampLabel,
        TextStyle(
          color: const Color(0xFF34D399),
          fontSize: subFont,
          fontWeight: FontWeight.w600,
          fontFamily: 'monospace',
          height: 1.2,
        ),
      );

      final addressPainter = addressText != null
          ? buildPainter(
              addressText,
              TextStyle(
                color: const Color(0xFFF8FAFC),
                fontSize: subFont,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
              maxLines: 2,
            )
          : null;

      final coordsPainter = buildPainter(
        coordsLine,
        TextStyle(
          color: location.hasCoordinates
              ? const Color(0xFFCBD5E1)
              : const Color(0xFFFCD34D),
          fontSize: subFont,
          fontWeight: FontWeight.w500,
          fontFamily: 'monospace',
          height: 1.2,
        ),
      );

      var contentHeight = titlePainter.height + gap + timePainter.height + gap + coordsPainter.height;
      if (addressPainter != null) {
        contentHeight += gap + addressPainter.height;
      }

      final barHeight = (padY * 2) + contentHeight;
      final barTop = math.max(0.0, height - barHeight);

      // Background strip semi-transparan dengan aksen garis emerald di bagian atas
      canvas.drawRect(
        ui.Rect.fromLTWH(0, barTop, width.toDouble(), barHeight),
        ui.Paint()..color = const Color(0xD60F172A),
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(0, barTop, width.toDouble(), math.max(3.0, height * 0.004)),
        ui.Paint()..color = const Color(0xFF10B981),
      );

      var cursorY = barTop + padY;
      titlePainter.paint(canvas, ui.Offset(padX, cursorY));
      cursorY += titlePainter.height + gap;

      timePainter.paint(canvas, ui.Offset(padX, cursorY));
      cursorY += timePainter.height + gap;

      if (addressPainter != null) {
        addressPainter.paint(canvas, ui.Offset(padX, cursorY));
        cursorY += addressPainter.height + gap;
      }

      coordsPainter.paint(canvas, ui.Offset(padX, cursorY));

      final picture = recorder.endRecording();
      final rendered = await picture.toImage(width, height);
      try {
        final byteData =
            await rendered.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (byteData == null) {
          throw StateError('Gagal membaca buffer gambar watermark.');
        }

        final jpegBytes = await compute(
          _encodeRgbaToJpeg,
          _JpegEncodePayload(
            rgbaBytes: byteData.buffer.asUint8List(),
            width: width,
            height: height,
            quality: 88,
          ),
        );

        final fileStamp = DateFormat('yyyyMMdd_HHmmss').format(now);
        final summary = addressText != null
            ? '$coordsLine | ${location.address!.trim()}'
            : coordsLine;

        return WatermarkedPhotoResult(
          bytes: jpegBytes,
          fileName: '${filePrefix}_$fileStamp.jpg',
          timestampLabel: timestampLabel,
          locationSummary: summary,
        );
      } finally {
        rendered.dispose();
        picture.dispose();
      }
    } finally {
      sourceImage.dispose();
    }
  }
}

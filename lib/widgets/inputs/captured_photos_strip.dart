import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../services/api_service.dart';

class CapturedPhotoItem {
  final Uint8List bytes;
  final String? filePath;
  final String fileName;
  final String? timestampLabel;
  final String? locationSummary;

  const CapturedPhotoItem({
    required this.bytes,
    this.filePath,
    required this.fileName,
    this.timestampLabel,
    this.locationSummary,
  });

  PhotoUploadFile toUploadFile() => PhotoUploadFile(
        filePath: null,
        bytes: bytes,
        fileName: fileName,
      );
}

class CapturedPhotosStrip extends StatefulWidget {
  final List<CapturedPhotoItem> photos;
  final int maxPhotos;
  final ValueChanged<int> onRemove;

  const CapturedPhotosStrip({
    super.key,
    required this.photos,
    this.maxPhotos = 5,
    required this.onRemove,
  });

  @override
  State<CapturedPhotosStrip> createState() => _CapturedPhotosStripState();
}

class _CapturedPhotosStripState extends State<CapturedPhotosStrip> {
  int _activeIndex = 0;

  @override
  void didUpdateWidget(covariant CapturedPhotosStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photos.length > oldWidget.photos.length) {
      _activeIndex = widget.photos.length - 1;
    } else if (_activeIndex >= widget.photos.length &&
        widget.photos.isNotEmpty) {
      _activeIndex = widget.photos.length - 1;
    }
  }

  void _openFullscreen(CapturedPhotoItem item, int index) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Image.memory(item.bytes, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 48,
              child: Text(
                'Foto ${index + 1} dari ${widget.photos.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                tooltip: 'Tutup',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) return const SizedBox.shrink();

    final safeIndex = _activeIndex.clamp(0, widget.photos.length - 1);
    final active = widget.photos[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Foto Terpilih (${widget.photos.length}/${widget.maxPhotos})',
              style: AppTypography.smallHint.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Ketuk foto untuk perbesar',
              style: AppTypography.smallHint.copyWith(fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ...List.generate(widget.photos.length, (index) {
          final item = widget.photos[index];
          final isSelected = index == safeIndex;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _activeIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brandPrimary.withValues(alpha: 0.06)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.brandPrimary
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.memory(
                        item.bytes,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.fileName,
                            style: AppTypography.smallHint.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatBytes(item.bytes.lengthInBytes),
                            style: AppTypography.smallHint.copyWith(
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Lihat foto',
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.brandPrimary,
                      ),
                      onPressed: () => _openFullscreen(item, index),
                    ),
                    IconButton(
                      tooltip: 'Hapus foto',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.statusAlpa,
                      ),
                      onPressed: () => widget.onRemove(index),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.xs),
        GestureDetector(
          onTap: () => _openFullscreen(active, safeIndex),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 170,
              width: double.infinity,
              color: const Color(0xFF020617),
              child: Image.memory(
                active.bytes,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        if (active.timestampLabel != null || active.locationSummary != null) ...[
          const SizedBox(height: 6),
          if (active.timestampLabel != null)
            Text(
              active.timestampLabel!,
              style: AppTypography.smallHint.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          if (active.locationSummary != null)
            Text(
              active.locationSummary!,
              style: AppTypography.smallHint.copyWith(
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
        ],
      ],
    );
  }
}

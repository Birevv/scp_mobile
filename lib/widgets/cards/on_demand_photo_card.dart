import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_typography.dart';
import '../../services/api_service.dart';

/// Widget foto on-demand untuk daftar, riwayat, detail, dan mode edit.
/// Tidak mengunduh gambar saat pertama kali dirender; foto baru diunduh dan ditampilkan
/// setelah pengguna menekan tombol "Download & Tampilkan Foto".
class OnDemandPhotoCard extends StatefulWidget {
  final ApiService apiService;
  final String rawPhotoUrl;
  final String title;
  final bool compact;

  const OnDemandPhotoCard({
    super.key,
    required this.apiService,
    required this.rawPhotoUrl,
    this.title = 'Bukti Foto',
    this.compact = false,
  });

  @override
  State<OnDemandPhotoCard> createState() => _OnDemandPhotoCardState();
}

class _OnDemandPhotoCardState extends State<OnDemandPhotoCard> {
  Uint8List? _downloadedBytes;
  bool _isDownloading = false;
  bool _isVisible = false;
  String? _errorMessage;

  Future<void> _downloadAndShow() async {
    if (_downloadedBytes != null) {
      setState(() => _isVisible = true);
      return;
    }

    setState(() {
      _isDownloading = true;
      _errorMessage = null;
    });

    final result = await widget.apiService.downloadMedia(widget.rawPhotoUrl);
    if (!mounted) return;

    if (!result.isSuccess) {
      setState(() {
        _isDownloading = false;
        _errorMessage =
            result.errorMessage ?? 'Foto tidak dapat diunduh dari server.';
      });
      return;
    }

    setState(() {
      _downloadedBytes = result.bytes;
      _isDownloading = false;
      _isVisible = true;
    });
  }

  void _openFullscreen() {
    if (_downloadedBytes == null) return;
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
                child: Image.memory(
                  _downloadedBytes!,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 48,
              child: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(widget.compact ? 10 : 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.photo_outlined,
                  size: 18,
                  color: AppColors.brandPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.title,
                    style: AppTypography.cardTitle.copyWith(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                style: AppTypography.smallHint.copyWith(
                  color: AppColors.statusAlpa,
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isDownloading ? null : _downloadAndShow,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brandPrimary,
                  side: const BorderSide(color: AppColors.brandPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _isDownloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  _isDownloading
                      ? 'Mengunduh Foto...'
                      : (_errorMessage != null
                          ? 'Coba Unduh Ulang Foto'
                          : 'Download & Tampilkan Foto'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _openFullscreen,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: widget.compact ? 170 : 200,
              width: double.infinity,
              color: const Color(0xFF020617),
              child: Image.memory(
                _downloadedBytes!,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: _openFullscreen,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brandPrimary,
                minimumSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.zoom_in_rounded, size: 18),
              label: const Text(
                'Perbesar Foto',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _isVisible = false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.visibility_off_outlined, size: 18),
              label: const Text(
                'Sembunyikan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

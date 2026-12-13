import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'api_service.dart';

enum GpsFetchStatus {
  idle,
  loading,
  ready,
  denied,
  deniedForever,
  serviceDisabled,
  unavailable,
}

class GpsLocationData {
  final GpsFetchStatus status;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String? address;
  final bool addressLoading;
  final String? errorMessage;

  const GpsLocationData({
    this.status = GpsFetchStatus.idle,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.address,
    this.addressLoading = false,
    this.errorMessage,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  String? get formattedCoordinates {
    if (!hasCoordinates) return null;
    final coords =
        '${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}';
    final acc = accuracy != null && accuracy!.isFinite
        ? ' (±${accuracy!.round()}m)'
        : '';
    return 'Koordinat: $coords$acc';
  }

  String get primaryText {
    switch (status) {
      case GpsFetchStatus.loading:
        return 'Mengambil lokasi GPS...';
      case GpsFetchStatus.ready:
        if (address != null && address!.trim().isNotEmpty) {
          return 'Lokasi: ${address!.trim()}';
        }
        if (addressLoading) {
          return 'Mencari keterangan alamat lokasi...';
        }
        return 'Koordinat GPS terdeteksi';
      case GpsFetchStatus.denied:
        return errorMessage ??
            'Izin lokasi ditolak. Aktifkan izin lokasi agar keterangan lokasi tercatat.';
      case GpsFetchStatus.deniedForever:
        return errorMessage ??
            'Izin lokasi diblokir permanen. Buka pengaturan aplikasi untuk mengaktifkan lokasi.';
      case GpsFetchStatus.serviceDisabled:
        return errorMessage ??
            'Layanan GPS perangkat sedang nonaktif. Aktifkan GPS untuk mencatat lokasi.';
      case GpsFetchStatus.unavailable:
        return errorMessage ?? 'Lokasi GPS belum tersedia pada perangkat ini.';
      case GpsFetchStatus.idle:
        return 'Menunggu koordinat GPS...';
    }
  }

  GpsLocationData copyWith({
    GpsFetchStatus? status,
    double? latitude,
    double? longitude,
    double? accuracy,
    String? address,
    bool clearAddress = false,
    bool? addressLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GpsLocationData(
      status: status ?? this.status,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      address: clearAddress ? null : (address ?? this.address),
      addressLoading: addressLoading ?? this.addressLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LocationService {
  /// Optional override for unit/widget tests to simulate GPS without platform channels.
  static Future<GpsLocationData> Function()? testLocationProvider;

  /// Mengambil koordinat GPS terbaik lalu mengambil keterangan alamat dari server SCP.
  /// Tidak melempar exception agar tidak menghalangi pengambilan foto bila GPS gagal.
  static Future<GpsLocationData> fetchCurrentLocation({
    required ApiService apiService,
    void Function(GpsLocationData progress)? onProgress,
  }) async {
    if (testLocationProvider != null) {
      return testLocationProvider!();
    }

    // Di lingkungan headless flutter_test tanpa mock platform channel, hindari
    // hanging MethodChannel / spinner tak terbatas pada pumpAndSettle().
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return const GpsLocationData(
        status: GpsFetchStatus.unavailable,
        errorMessage: 'Lokasi GPS tidak tersedia pada lingkungan pengujian.',
      );
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 3));
      if (!serviceEnabled) {
        return const GpsLocationData(
          status: GpsFetchStatus.serviceDisabled,
          errorMessage:
              'GPS perangkat nonaktif. Foto tetap dapat diambil tanpa koordinat GPS.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const GpsLocationData(
          status: GpsFetchStatus.denied,
          errorMessage:
              'Izin lokasi ditolak. Foto tetap dapat diambil tanpa koordinat GPS.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const GpsLocationData(
          status: GpsFetchStatus.deniedForever,
          errorMessage:
              'Izin lokasi diblokir permanen. Buka Pengaturan untuk mengaktifkan GPS.',
        );
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        return const GpsLocationData(
          status: GpsFetchStatus.unavailable,
          errorMessage:
              'Waktu pencarian GPS habis. Ketuk Perbarui GPS untuk mencoba lagi.',
        );
      }

      final readyWithCoords = GpsLocationData(
        status: GpsFetchStatus.ready,
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
        addressLoading: true,
      );
      onProgress?.call(readyWithCoords);

      final resolvedAddress = await apiService.reverseGeocode(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
      );

      return readyWithCoords.copyWith(
        address: resolvedAddress,
        addressLoading: false,
      );
    } catch (_) {
      return const GpsLocationData(
        status: GpsFetchStatus.unavailable,
        errorMessage: 'Lokasi GPS tidak tersedia saat ini.',
      );
    }
  }

  static Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  static Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;

class PhotoUploadFile {
  final String? filePath;
  final Uint8List? bytes;
  final String fileName;

  const PhotoUploadFile({
    this.filePath,
    this.bytes,
    required this.fileName,
  });

  bool get hasPayload =>
      bytes != null || (filePath != null && filePath!.isNotEmpty);
}

class ApiResponse {
  final bool success;
  final int statusCode;
  final String message;
  final dynamic data;
  final Map<String, dynamic>? errors;

  const ApiResponse({
    required this.success,
    required this.statusCode,
    required this.message,
    this.data,
    this.errors,
  });

  bool get isNetworkError => statusCode == 0;
  bool get isUnauthorized => statusCode == 401;
}

class MediaDownloadResult {
  final Uint8List? bytes;
  final int? statusCode;
  final String? errorMessage;

  const MediaDownloadResult({
    this.bytes,
    this.statusCode,
    this.errorMessage,
  });

  bool get isSuccess => bytes != null && bytes!.isNotEmpty;
}

/// HTTP client integrated with the Laravel Sanctum REST API (`/api/*`).
///
/// Matches the contracts defined in `SCP_SMK/routes/api.php` and `ApiResponser`.
class ApiService {
  String _baseUrl;
  String? _authToken;
  final http.Client _client;
  void Function()? onUnauthorized;

  ApiService({
    String baseUrl = const String.fromEnvironment(
      'SCP_API_URL',
      defaultValue: 'https://progreskelas.my.id/api',
    ),
    http.Client? client,
    this.onUnauthorized,
  })  : _baseUrl = baseUrl,
        _client = client ?? http.Client();

  String get baseUrl => _baseUrl;
  String? get authToken => _authToken;
  bool get hasToken => _authToken != null && _authToken!.isNotEmpty;

  /// Closes the underlying HTTP client and releases network resources.
  void close() => _client.close();

  /// Normalizes API media URLs against the active backend origin.
  ///
  /// Rewrites localhost and relative storage paths so images load on devices.
  String? resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim().replaceAll('\\', '/');
    if (trimmed.isEmpty) return null;

    final baseUri = Uri.tryParse(_baseUrl);
    final origin = baseUri != null && baseUri.hasScheme && baseUri.host.isNotEmpty
        ? '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}'
        : _baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final mediaUri = Uri.tryParse(trimmed);
      if (mediaUri != null &&
          (mediaUri.host == 'localhost' || mediaUri.host == '127.0.0.1') &&
          origin.isNotEmpty) {
        final cleanPath = mediaUri.path.startsWith('/')
            ? mediaUri.path
            : '/${mediaUri.path}';
        return '$origin$cleanPath';
      }
      if (mediaUri != null &&
          baseUri != null &&
          mediaUri.scheme == 'http' &&
          baseUri.scheme == 'https' &&
          mediaUri.host.toLowerCase() == baseUri.host.toLowerCase()) {
        return mediaUri.replace(scheme: 'https').toString();
      }
      return trimmed;
    }

    if (trimmed.startsWith('/')) {
      return '$origin$trimmed';
    }

    if (trimmed.startsWith('storage/')) {
      return '$origin/$trimmed';
    }

    return '$origin/storage/$trimmed';
  }

  void setBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    _baseUrl =
        trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Map<String, String> _headers({bool isJson = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (isJson) {
      headers['Content-Type'] = 'application/json; charset=UTF-8';
    }
    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  ApiResponse _parseResponse(http.Response response, {bool isLogin = false}) {
    if (!isLogin && response.statusCode == 401) {
      onUnauthorized?.call();
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final bool isOk = (decoded['success'] == true) ||
            (decoded['status'] == 'success') ||
            (response.statusCode >= 200 &&
                response.statusCode < 300 &&
                decoded['success'] != false);

        String msg =
            (decoded['message'] ?? (isOk ? 'Berhasil' : 'Terjadi kesalahan'))
                .toString();
        if (isLogin && response.statusCode == 401) {
          msg = 'Username atau kata sandi tidak sesuai.';
        }

        return ApiResponse(
          success: isOk,
          statusCode: response.statusCode,
          message: msg,
          data: decoded['data'] ?? decoded,
          errors: decoded['errors'] is Map<String, dynamic>
              ? decoded['errors'] as Map<String, dynamic>
              : null,
        );
      }
    } catch (_) {}

    if (response.statusCode == 401) {
      return const ApiResponse(
        success: false,
        statusCode: 401,
        message: 'Username atau kata sandi tidak sesuai.',
      );
    }

    return ApiResponse(
      success: response.statusCode >= 200 && response.statusCode < 300,
      statusCode: response.statusCode,
      message: response.statusCode >= 500
          ? 'Terjadi gangguan pada server sekolah. Silakan coba beberapa saat lagi.'
          : 'Permintaan tidak dapat diproses (HTTP ${response.statusCode}).',
    );
  }

  static const ApiResponse _networkErrorResponse = ApiResponse(
    success: false,
    statusCode: 0,
    message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
  );

  static const ApiResponse _timeoutErrorResponse = ApiResponse(
    success: false,
    statusCode: 0,
    message: 'Koneksi ke server melebihi batas waktu. Periksa koneksi internet lalu coba lagi.',
  );

  static const ApiResponse _uploadTimeoutErrorResponse = ApiResponse(
    success: false,
    statusCode: 0,
    message: 'Waktu unggah foto habis. Periksa koneksi internet Anda lalu coba lagi.',
  );

  static const ApiResponse _fileReadErrorResponse = ApiResponse(
    success: false,
    statusCode: 0,
    message: 'File foto tidak dapat dibaca. Silakan ambil foto ulang.',
  );

  bool _isLocalFileError(Object error) {
    final typeName = error.runtimeType.toString();
    return error is UnsupportedError ||
        typeName.contains('FileSystemException') ||
        typeName.contains('PathNotFoundException');
  }

  Future<ApiResponse> get(String path, {Map<String, String>? query}) async {
    try {
      final res = await _client
          .get(_uri(path, query), headers: _headers())
          .timeout(const Duration(seconds: 12));
      return _parseResponse(res);
    } on TimeoutException {
      return _timeoutErrorResponse;
    } catch (_) {
      return _networkErrorResponse;
    }
  }

  Future<ApiResponse> post(
    String path,
    Map<String, dynamic> body, {
    bool isLogin = false,
  }) async {
    try {
      final res = await _client
          .post(_uri(path), headers: _headers(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _parseResponse(res, isLogin: isLogin);
    } on TimeoutException {
      return _timeoutErrorResponse;
    } catch (_) {
      return _networkErrorResponse;
    }
  }

  Future<ApiResponse> put(String path, Map<String, dynamic> body) async {
    try {
      final res = await _client
          .put(_uri(path), headers: _headers(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _parseResponse(res);
    } on TimeoutException {
      return _timeoutErrorResponse;
    } catch (_) {
      return _networkErrorResponse;
    }
  }

  Future<ApiResponse> delete(String path) async {
    try {
      final res = await _client
          .delete(_uri(path), headers: _headers())
          .timeout(const Duration(seconds: 12));
      return _parseResponse(res);
    } on TimeoutException {
      return _timeoutErrorResponse;
    } catch (_) {
      return _networkErrorResponse;
    }
  }

  Future<ApiResponse> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
    String? filesField,
    List<PhotoUploadFile>? files,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers.addAll(_headers(isJson: false));
      request.fields.addAll(fields);

      if (filesField != null && files != null && files.isNotEmpty) {
        for (var i = 0; i < files.length; i++) {
          final item = files[i];
          if (!item.hasPayload) continue;
          final fieldName = '$filesField[$i]';
          final mediaType = _resolveMediaType(item.fileName, item.filePath);
          if (item.bytes != null) {
            request.files.add(
              http.MultipartFile.fromBytes(
                fieldName,
                item.bytes!,
                filename: item.fileName,
                contentType: mediaType,
              ),
            );
          } else if (item.filePath != null && item.filePath!.isNotEmpty) {
            request.files.add(
              await http.MultipartFile.fromPath(
                fieldName,
                item.filePath!,
                filename: item.fileName,
                contentType: mediaType,
              ),
            );
          }
        }
      } else if (fileField != null) {
        final mediaType = _resolveMediaType(fileName, filePath);
        if (fileBytes != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              fileBytes,
              filename: fileName ?? 'upload.jpg',
              contentType: mediaType,
            ),
          );
        } else if (filePath != null && filePath.isNotEmpty) {
          request.files.add(
            await http.MultipartFile.fromPath(
              fileField,
              filePath,
              filename: fileName,
              contentType: mediaType,
            ),
          );
        }
      }

      final response = await () async {
        final streamed = await _client.send(request);
        return http.Response.fromStream(streamed);
      }().timeout(timeout);
      return _parseResponse(response);
    } on TimeoutException {
      return _uploadTimeoutErrorResponse;
    } catch (e) {
      if (_isLocalFileError(e)) {
        return _fileReadErrorResponse;
      }
      return _networkErrorResponse;
    }
  }

  MediaType _resolveMediaType(String? name, String? path) {
    final target = name ?? path ?? '';
    return switch (p.extension(target).toLowerCase()) {
      '.png' => MediaType('image', 'png'),
      '.pdf' => MediaType('application', 'pdf'),
      '.webp' => MediaType('image', 'webp'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  // Auth and profile endpoints.

  /// Authenticates a user via `POST /api/login`.
  Future<ApiResponse> login({
    required String loginIdentifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final res = await post(
      '/login',
      {
        'login': loginIdentifier,
        'username': loginIdentifier,
        'identity_number': loginIdentifier,
        'password': password,
        'remember_me': rememberMe,
      },
      isLogin: true,
    );
    if (res.success && res.data is Map) {
      final token = res.data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        setAuthToken(token);
      }
    }
    return res;
  }

  /// Revokes the active session token via `POST /api/logout`.
  Future<ApiResponse> logout() async {
    final res = await post('/logout', {});
    setAuthToken(null);
    return res;
  }

  /// Fetches the authenticated user profile via `GET /api/me`.
  Future<ApiResponse> fetchMe() => get('/me');

  /// Updates the authenticated user's profile via `PUT /api/profile`.
  Future<ApiResponse> updateProfile({
    required String fullName,
    required String email,
    String? phone,
  }) =>
      put('/profile', {
        'full_name': fullName,
        'email': email,
        'phone': ?phone,
      });

  /// Updates the authenticated user's password via `PUT /api/profile/password`.
  Future<ApiResponse> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) =>
      put('/profile/password', {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      });

  /// Sends a password reset OTP email via `POST /api/forgot-password/send-otp`.
  Future<ApiResponse> sendForgotPasswordOtp({required String email}) =>
      post('/forgot-password/send-otp', {'email': email});

  /// Resets the user's password with an OTP via `POST /api/forgot-password/reset`.
  Future<ApiResponse> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) =>
      post('/forgot-password/reset', {
        'email': email,
        'otp': otp,
        'password': password,
        'password_confirmation': passwordConfirmation,
      });

  // Reference endpoints.

  Future<ApiResponse> fetchClassrooms() => get('/references/classrooms');
  Future<ApiResponse> fetchRooms() => get('/references/rooms');
  Future<ApiResponse> fetchSubjects() => get('/references/subjects');
  Future<ApiResponse> fetchCalendarEvents({
    int? month,
    int? year,
    String? grade,
  }) {
    final q = <String, String>{};
    if (month != null) q['month'] = month.toString();
    if (year != null) q['year'] = year.toString();
    if (grade != null) q['grade'] = grade;
    return get('/references/calendar-events', query: q);
  }

  // Student endpoints.

  Future<ApiResponse> fetchStudentDashboard() => get('/student/dashboard');
  Future<ApiResponse> fetchStudentSchedules({
    String? cycleType,
    String? dayOfWeek,
  }) {
    final q = <String, String>{};
    if (cycleType != null && cycleType.isNotEmpty) q['cycle_type'] = cycleType;
    if (dayOfWeek != null && dayOfWeek.isNotEmpty) q['day_of_week'] = dayOfWeek;
    return get('/student/schedules', query: q.isNotEmpty ? q : null);
  }
  Future<ApiResponse> fetchStudentTodaySchedules() =>
      get('/student/schedules/today');
  Future<ApiResponse> fetchStudentAttendanceSummary() =>
      get('/student/attendance-summary');
  Future<ApiResponse> fetchStudentAttendanceHistory({
    int? month,
    int? year,
    int page = 1,
    int perPage = 100,
  }) {
    final q = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (month != null) q['month'] = month.toString();
    if (year != null) q['year'] = year.toString();
    return get('/student/attendance-history', query: q);
  }

  Future<ApiResponse> fetchStudentLeaveRequests() =>
      get('/student/leave-requests');

  Future<ApiResponse> storeStudentLeaveRequest({
    required String startDate,
    required String endDate,
    required String reasonType,
    String? leaveTime,
    required String description,
    String? attachmentFilePath,
    Uint8List? attachmentBytes,
    String? attachmentFileName,
    List<PhotoUploadFile>? attachmentPhotos,
  }) {
    final fields = <String, String>{
      'start_date': startDate,
      'end_date': endDate,
      'reason_type': reasonType,
      if (leaveTime != null && leaveTime.isNotEmpty) 'leave_time': leaveTime,
      'description': description,
    };

    if (attachmentPhotos != null && attachmentPhotos.isNotEmpty) {
      return postMultipart(
        '/student/leave-requests',
        fields: fields,
        filesField: 'attachment_photos',
        files: attachmentPhotos,
      );
    }

    if (attachmentFilePath != null || attachmentBytes != null) {
      return postMultipart(
        '/student/leave-requests',
        fields: fields,
        fileField: 'attachment_photo',
        filePath: attachmentFilePath,
        fileBytes: attachmentBytes,
        fileName: attachmentFileName,
      );
    }

    return post('/student/leave-requests', fields);
  }

  Future<ApiResponse> deleteStudentLeaveRequest(String id) =>
      delete('/student/leave-requests/$id');

  Future<ApiResponse> fetchStudentPklJournals({
    int? month,
    int? year,
    int page = 1,
    int perPage = 5,
  }) {
    final q = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (month != null) q['month'] = month.toString();
    if (year != null) q['year'] = year.toString();
    return get('/student/pkl-journals', query: q);
  }

  Future<ApiResponse> storeStudentPklJournal({
    required String date,
    required String status,
    String? workMode,
    String? workplaceName,
    required String activityDescription,
    String? notes,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
  }) {
    final fields = <String, String>{
      'date': date,
      'status': status,
      if (workMode != null && workMode.isNotEmpty) 'work_mode': workMode,
      if (workplaceName != null && workplaceName.isNotEmpty)
        'workplace_name': workplaceName,
      'activity_description': activityDescription,
      if (notes != null) 'notes': notes.trim(),
    };

    if (photos != null && photos.isNotEmpty) {
      return postMultipart(
        '/student/pkl-journals',
        fields: fields,
        filesField: 'activity_photos',
        files: photos,
      );
    }

    if (photoFilePath != null || photoBytes != null) {
      return postMultipart(
        '/student/pkl-journals',
        fields: fields,
        fileField: 'activity_photo',
        filePath: photoFilePath,
        fileBytes: photoBytes,
        fileName: photoFileName,
      );
    }

    return post('/student/pkl-journals', fields);
  }

  Future<ApiResponse> updateStudentPklJournal({
    required String id,
    required String status,
    String? workMode,
    String? workplaceName,
    required String activityDescription,
    String? notes,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
    List<String>? existingPhotos,
  }) {
    final fields = <String, String>{
      'status': status,
      if (workMode != null && workMode.isNotEmpty) 'work_mode': workMode,
      if (workplaceName != null && workplaceName.isNotEmpty)
        'workplace_name': workplaceName,
      'activity_description': activityDescription,
      if (notes != null) 'notes': notes.trim(),
    };

    final hasMultiPhotos = photos != null && photos.isNotEmpty;
    final hasExistingList = existingPhotos != null;

    if (hasMultiPhotos || hasExistingList) {
      final multipartFields = <String, String>{
        '_method': 'PUT',
        ...fields,
      };
      if (existingPhotos != null) {
        if (existingPhotos.isEmpty) {
          multipartFields['existing_photos[0]'] = '';
        } else {
          for (var i = 0; i < existingPhotos.length; i++) {
            multipartFields['existing_photos[$i]'] = existingPhotos[i];
          }
        }
      }
      return postMultipart(
        '/student/pkl-journals/$id',
        fields: multipartFields,
        filesField: hasMultiPhotos ? 'activity_photos' : null,
        files: photos,
      );
    }

    if (photoFilePath != null || photoBytes != null) {
      return postMultipart(
        '/student/pkl-journals/$id',
        fields: {
          '_method': 'PUT',
          ...fields,
        },
        fileField: 'activity_photo',
        filePath: photoFilePath,
        fileBytes: photoBytes,
        fileName: photoFileName,
      );
    }

    return put('/student/pkl-journals/$id', fields);
  }

  // Teacher endpoints.

  Future<ApiResponse> fetchTeacherDashboard() => get('/teacher/dashboard');

  Future<ApiResponse> fetchTeacherSchedules({
    String? cycleType,
    String? classroomId,
  }) {
    final q = <String, String>{};
    if (cycleType != null) q['cycle_type'] = cycleType;
    if (classroomId != null) q['classroom_id'] = classroomId;
    return get('/teacher/schedules', query: q);
  }

  Future<ApiResponse> storeTeacherSchedule({
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required int classroomId,
    required int roomId,
    required int subjectId,
    required String cycleType,
  }) =>
      post('/teacher/schedules', {
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'classroom_id': classroomId,
        'room_id': roomId,
        'subject_id': subjectId,
        'cycle_type': cycleType,
      });

  Future<ApiResponse> fetchScheduleStudents(String scheduleId) =>
      get('/teacher/schedules/$scheduleId/students');

  Future<ApiResponse> fetchTeacherJournals({
    int? month,
    int? year,
    String? cycleType,
    int page = 1,
    int perPage = 5,
  }) {
    final q = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (month != null) q['month'] = month.toString();
    if (year != null) q['year'] = year.toString();
    if (cycleType != null) q['cycle_type'] = cycleType;
    return get('/teacher/journals', query: q);
  }

  Future<ApiResponse> storeTeacherJournal({
    required String scheduleId,
    required String date,
    required String teachingMaterial,
    required String notes,
    required List<Map<String, dynamic>> attendances,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
  }) {
    final fields = <String, String>{
      'schedule_id': scheduleId,
      'date': date,
      'teaching_material': teachingMaterial,
      'notes': notes,
    };

    for (var i = 0; i < attendances.length; i++) {
      final att = attendances[i];
      fields['attendances[$i][student_id]'] = att['student_id'].toString();
      fields['attendances[$i][status]'] = att['status'].toString();
      if (att['notes'] != null && att['notes'].toString().isNotEmpty) {
        fields['attendances[$i][notes]'] = att['notes'].toString();
      }
    }

    if (photos != null && photos.isNotEmpty) {
      return postMultipart(
        '/teacher/journals',
        fields: fields,
        filesField: 'activity_photos',
        files: photos,
      );
    }

    return postMultipart(
      '/teacher/journals',
      fields: fields,
      fileField: 'activity_photo',
      filePath: photoFilePath,
      fileBytes: photoBytes,
      fileName: photoFileName ?? 'activity_photo.jpg',
    );
  }

  Future<ApiResponse> fetchTeacherJournalDetail(String journalId) =>
      get('/teacher/journals/$journalId');

  Future<ApiResponse> updateTeacherJournal({
    required String journalId,
    required String teachingMaterial,
    required String notes,
    List<Map<String, dynamic>>? attendances,
    String? photoFilePath,
    Uint8List? photoBytes,
    String? photoFileName,
    List<PhotoUploadFile>? photos,
    List<String>? existingPhotos,
  }) {
    final hasMultiPhotos = photos != null && photos.isNotEmpty;
    final hasExistingList = existingPhotos != null;
    final hasNewPhoto =
        (photoFilePath != null && photoFilePath.isNotEmpty) || photoBytes != null;

    if (hasMultiPhotos || hasExistingList || hasNewPhoto) {
      final fields = <String, String>{
        'teaching_material': teachingMaterial,
        'notes': notes,
      };

      if (attendances != null) {
        for (var i = 0; i < attendances.length; i++) {
          final att = attendances[i];
          fields['attendances[$i][student_id]'] = att['student_id'].toString();
          fields['attendances[$i][status]'] = att['status'].toString();
          if (att['notes'] != null && att['notes'].toString().isNotEmpty) {
            fields['attendances[$i][notes]'] = att['notes'].toString();
          }
        }
      }

      if (existingPhotos != null) {
        if (existingPhotos.isEmpty) {
          fields['existing_photos[0]'] = '';
        } else {
          for (var i = 0; i < existingPhotos.length; i++) {
            fields['existing_photos[$i]'] = existingPhotos[i];
          }
        }
      }

      if (hasMultiPhotos || hasExistingList) {
        return postMultipart(
          '/teacher/journals/$journalId',
          fields: fields,
          filesField: hasMultiPhotos ? 'activity_photos' : null,
          files: photos,
        );
      }

      return postMultipart(
        '/teacher/journals/$journalId',
        fields: fields,
        fileField: 'activity_photo',
        filePath: photoFilePath,
        fileBytes: photoBytes,
        fileName: photoFileName ?? 'activity_photo.jpg',
      );
    }

    return put('/teacher/journals/$journalId', {
      'teaching_material': teachingMaterial,
      'notes': notes,
      if (attendances != null && attendances.isNotEmpty)
        'attendances': attendances,
    });
  }

  // Homeroom and counseling teacher endpoints.

  Future<ApiResponse> fetchHomeroomClassrooms() =>
      get('/homeroom/classrooms');

  Future<ApiResponse> fetchHomeroomDashboard({Object? classroomId}) {
    final q = <String, String>{};
    if (classroomId != null && classroomId != 'all') {
      q['classroom_id'] = classroomId.toString();
    }
    return get('/homeroom/dashboard', query: q.isNotEmpty ? q : null);
  }

  Future<ApiResponse> fetchHomeroomStudents({Object? classroomId}) {
    final q = <String, String>{};
    if (classroomId != null && classroomId != 'all') {
      q['classroom_id'] = classroomId.toString();
    }
    return get('/homeroom/students', query: q.isNotEmpty ? q : null);
  }

  Future<ApiResponse> fetchHomeroomLeaveRequests({String? status}) {
    final q = <String, String>{};
    if (status != null && status != 'All') q['status'] = status;
    return get('/homeroom/leave-requests', query: q);
  }

  Future<ApiResponse> fetchHomeroomLeaveDetail(String id) =>
      get('/homeroom/leave-requests/$id');

  Future<ApiResponse> verifyHomeroomLeaveRequest({
    required String id,
    required String status, // 'Approved' | 'Rejected'
    String? rejectionNote,
  }) =>
      put('/homeroom/leave-requests/$id/verify', {
        'status': status,
        'rejection_note': ?rejectionNote,
        'notes': ?rejectionNote,
      });

  // Geolocation and media helpers.

  /// Resolves GPS coordinates to an Indonesian address through the SCP server.
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
    double? accuracy,
  }) async {
    try {
      final query = <String, String>{
        'lat': latitude.toStringAsFixed(6),
        'lng': longitude.toStringAsFixed(6),
        if (accuracy != null && accuracy.isFinite)
          'accuracy': accuracy.toStringAsFixed(1),
      };
      final response = await _client
          .get(_uri('/reverse-geocode', query), headers: _headers())
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final addr = decoded['address']?.toString().trim();
        if (addr != null && addr.isNotEmpty) return addr;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String? _buildAuthenticatedMediaUrl(String resolvedUrl) {
    final mediaUri = Uri.tryParse(resolvedUrl);
    final baseUri = Uri.tryParse(_baseUrl);
    if (mediaUri == null || baseUri == null || baseUri.host.isEmpty) {
      return null;
    }
    if (mediaUri.host.toLowerCase() != baseUri.host.toLowerCase()) {
      return null;
    }
    final normalizedPath = mediaUri.path;
    final apiMediaPrefix = '${baseUri.path.replaceFirst(RegExp(r'/$'), '')}/media/';
    if (normalizedPath.startsWith(apiMediaPrefix) ||
        normalizedPath.startsWith('/api/media/')) {
      return resolvedUrl;
    }
    if (normalizedPath.startsWith('/storage/')) {
      final relative = normalizedPath.substring('/storage/'.length);
      if (relative.isNotEmpty) {
        return '$_baseUrl/media/$relative';
      }
    }
    return null;
  }

  bool _isValidMediaResponse(http.Response response) {
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        response.bodyBytes.isEmpty) {
      return false;
    }
    final contentType = (response.headers['content-type'] ?? '').toLowerCase();
    if (contentType.startsWith('text/html') ||
        contentType.startsWith('application/json') ||
        contentType.startsWith('text/plain')) {
      return false;
    }
    return true;
  }

  /// Downloads raw media bytes with detailed status/error feedback.
  ///
  /// Prefers the authenticated `/api/media/{path}` endpoint (CORS-enabled and
  /// independent of public/storage symlinks) and falls back to the direct URL.
  Future<MediaDownloadResult> downloadMedia(String rawUrl) async {
    final resolved = resolveMediaUrl(rawUrl);
    if (resolved == null) {
      return const MediaDownloadResult(
        errorMessage: 'URL foto tidak valid.',
      );
    }

    int? lastStatusCode;

    if (hasToken) {
      final authMediaUrl = _buildAuthenticatedMediaUrl(resolved);
      if (authMediaUrl != null) {
        try {
          final authResponse = await _client
              .get(
                Uri.parse(authMediaUrl),
                headers: {
                  'Accept': 'image/*,application/pdf,*/*',
                  'Authorization': 'Bearer $_authToken',
                },
              )
              .timeout(const Duration(seconds: 20));
          lastStatusCode = authResponse.statusCode;

          if (_isValidMediaResponse(authResponse)) {
            return MediaDownloadResult(
              bytes: authResponse.bodyBytes,
              statusCode: authResponse.statusCode,
            );
          }

          if (authResponse.statusCode == 401) {
            onUnauthorized?.call();
            return const MediaDownloadResult(
              statusCode: 401,
              errorMessage: 'Sesi berakhir. Silakan login ulang.',
            );
          }

          if (authResponse.statusCode == 403) {
            return const MediaDownloadResult(
              statusCode: 403,
              errorMessage: 'Anda tidak memiliki izin melihat foto ini.',
            );
          }
        } catch (_) {
          // Fall through to direct media URL fallback below.
        }
      }
    }

    try {
      final headers = <String, String>{'Accept': 'image/*,application/pdf,*/*'};
      if (hasToken && resolved.contains('/api/media/')) {
        headers['Authorization'] = 'Bearer $_authToken';
      }
      final response = await _client
          .get(Uri.parse(resolved), headers: headers)
          .timeout(const Duration(seconds: 20));
      lastStatusCode = response.statusCode;

      if (_isValidMediaResponse(response)) {
        return MediaDownloadResult(
          bytes: response.bodyBytes,
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode == 404) {
        return const MediaDownloadResult(
          statusCode: 404,
          errorMessage: 'File foto tidak ditemukan di server.',
        );
      }

      if (response.statusCode == 403) {
        return const MediaDownloadResult(
          statusCode: 403,
          errorMessage: 'Akses foto ditolak oleh server.',
        );
      }

      return MediaDownloadResult(
        statusCode: lastStatusCode,
        errorMessage: 'Foto tidak dapat diunduh dari server.',
      );
    } on TimeoutException {
      return const MediaDownloadResult(
        errorMessage: 'Waktu unduh foto habis. Periksa koneksi internet Anda.',
      );
    } catch (_) {
      return MediaDownloadResult(
        statusCode: lastStatusCode,
        errorMessage: 'Foto tidak dapat diunduh dari server.',
      );
    }
  }

  /// Downloads raw image bytes on demand when the user requests a photo.
  Future<Uint8List?> downloadMediaBytes(String rawUrl) async {
    final result = await downloadMedia(rawUrl);
    return result.bytes;
  }

  // =========================================================================
  // Industry Mentor (Pembimbing Industri / DUDI) Endpoints
  // =========================================================================

  Future<ApiResponse> fetchIndustryDashboard() => get('/industry/dashboard');

  Future<ApiResponse> fetchIndustryJournals({
    String? validationStatus,
    String? status,
    int? dudiId,
    String? search,
    int? month,
    int? year,
    int page = 1,
    int perPage = 15,
  }) {
    final params = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (validationStatus != null &&
          validationStatus.isNotEmpty &&
          validationStatus != 'all')
        'validation_status': validationStatus,
      if (status != null && status.isNotEmpty && status != 'Semua')
        'status': status,
      if (dudiId != null) 'dudi_id': '$dudiId',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (month != null) 'month': '$month',
      if (year != null) 'year': '$year',
    };
    return get('/industry/journals', query: params);
  }

  Future<ApiResponse> validateIndustryJournal({
    required String journalId,
    required String validationStatus,
  }) =>
      put('/industry/journals/$journalId/validate', {
        'validation_status': validationStatus,
      });

  Future<ApiResponse> fetchIndustryPlacements({
    int? dudiId,
    String? search,
    String? assessmentStatus,
  }) {
    final params = <String, String>{
      if (dudiId != null) 'dudi_id': '$dudiId',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (assessmentStatus != null &&
          assessmentStatus.isNotEmpty &&
          assessmentStatus != 'all')
        'assessment_status': assessmentStatus,
    };
    return get('/industry/placements', query: params);
  }

  Future<ApiResponse> saveIndustryAssessment({
    required int placementId,
    String? instructorName,
    required int disciplineScore,
    String? tp1Description,
    required int teamworkScore,
    String? tp2Description,
    required int initiativeScore,
    String? tp3Description,
    required int responsibilityScore,
    String? tp4Description,
    required int technicalScore,
    String? tp5Description,
    String? industryNotes,
  }) =>
      put('/industry/placements/$placementId/assessment', {
        if (instructorName != null && instructorName.trim().isNotEmpty)
          'instructor_name': instructorName.trim(),
        'discipline_score': disciplineScore,
        if (tp1Description != null && tp1Description.trim().isNotEmpty)
          'tp1_description': tp1Description.trim(),
        'teamwork_score': teamworkScore,
        if (tp2Description != null && tp2Description.trim().isNotEmpty)
          'tp2_description': tp2Description.trim(),
        'initiative_score': initiativeScore,
        if (tp3Description != null && tp3Description.trim().isNotEmpty)
          'tp3_description': tp3Description.trim(),
        'responsibility_score': responsibilityScore,
        if (tp4Description != null && tp4Description.trim().isNotEmpty)
          'tp4_description': tp4Description.trim(),
        'technical_score': technicalScore,
        if (tp5Description != null && tp5Description.trim().isNotEmpty)
          'tp5_description': tp5Description.trim(),
        if (industryNotes != null && industryNotes.trim().isNotEmpty)
          'industry_notes': industryNotes.trim(),
      });
}

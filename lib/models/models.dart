import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../constants/app_colors.dart';

enum UserRole {
  siswa('Siswa'),
  guru('Guru Mata Pelajaran'),
  waliKelas('Wali Kelas'),
  guruBk('Guru BK'),
  pembimbingIndustri('Pembimbing Industri'),
  unsupported('Akses Panel Web');

  final String title;
  const UserRole(this.title);

  bool get isHomeroomOrBk =>
      this == UserRole.waliKelas || this == UserRole.guruBk;

  bool get isTeacher => this == UserRole.guru || this == UserRole.waliKelas;

  bool get isIndustryMentor => this == UserRole.pembimbingIndustri;

  bool get isMobileSupported => this != UserRole.unsupported;

  static UserRole fromApiRole(String? roleName) =>
      switch ((roleName ?? '').trim().toLowerCase()) {
        'siswa' => UserRole.siswa,
        'guru' => UserRole.guru,
        'wali kelas' => UserRole.waliKelas,
        'guru bk' => UserRole.guruBk,
        'pembimbing industri' ||
        'pembimbing_industri' ||
        'industri' =>
          UserRole.pembimbingIndustri,
        _ => UserRole.unsupported,
      };
}

enum CycleType {
  putaran1('Putaran 1', 'Minggu Blok 1 & 2 (Teori / Workshop A)'),
  putaran2('Putaran 2', 'Minggu Blok 3 & 4 (Praktik Tefa / Lab B)');

  final String label;
  final String description;
  const CycleType(this.label, this.description);

  static CycleType fromString(String? value) {
    if (value != null && value.toLowerCase().contains('2')) {
      return CycleType.putaran2;
    }
    return CycleType.putaran1;
  }
}

enum AttendanceStatus {
  hadir('Hadir', AppColors.successHadir, AppColors.alertGreenBg),
  izin('Izin', AppColors.infoIzin, AppColors.alertBlueBg),
  sakit('Sakit', AppColors.warningSakit, AppColors.alertAmberBg),
  alpa('Alpa', AppColors.errorAlpa, AppColors.alertRedBg);

  final String label;
  final Color color;
  final Color bgColor;
  const AttendanceStatus(this.label, this.color, this.bgColor);

  static AttendanceStatus fromString(String? status) =>
      switch ((status ?? '').toLowerCase()) {
        'izin' => AttendanceStatus.izin,
        'sakit' => AttendanceStatus.sakit,
        'alpa' => AttendanceStatus.alpa,
        _ => AttendanceStatus.hadir,
      };
}

enum LeaveStatus {
  pending('Pending', AppColors.statusPendingText, AppColors.statusPendingBg),
  approved('Approved', AppColors.statusApprovedText, AppColors.statusApprovedBg),
  rejected('Rejected', AppColors.statusRejectedText, AppColors.statusRejectedBg);

  final String label;
  final Color color;
  final Color bgColor;
  const LeaveStatus(this.label, this.color, this.bgColor);

  String get displayLabel => switch (this) {
        LeaveStatus.pending => 'Menunggu Verifikasi',
        LeaveStatus.approved => 'Disetujui',
        LeaveStatus.rejected => 'Ditolak',
      };

  static LeaveStatus fromString(String? value) =>
      switch ((value ?? '').toLowerCase()) {
        'approved' || 'disetujui' => LeaveStatus.approved,
        'rejected' || 'ditolak' => LeaveStatus.rejected,
        _ => LeaveStatus.pending,
      };
}

/// Leave categories aligned with the web backend `ReasonTypeEnum`.
///
/// Supports `sakit`, `izin`, `pulang_cepat`, and `kegiatan_luar`.
enum LeaveType {
  sakit('Sakit', 'Sakit', 'Surat Keterangan Dokter / Klinik', false),
  izin('Izin', 'Izin', 'Keperluan Keluarga / Mendesak', false),
  pulangCepat(
    'Pulang Cepat',
    'Pulang Cepat',
    'Izin Meninggalkan Sekolah Lebih Awal',
    true,
  ),
  kegiatanLuar(
    'Kegiatan Luar',
    'Kegiatan Luar',
    'Dispensasi Lomba / Tugas Sekolah',
    true,
  );

  final String label;
  final String apiValue;
  final String description;
  final bool requiresLeaveTime;
  const LeaveType(
    this.label,
    this.apiValue,
    this.description,
    this.requiresLeaveTime,
  );

  static LeaveType fromString(String? value) {
    final normalized = (value ?? '').toLowerCase().replaceAll(' ', '_');
    if (normalized.contains('sakit')) return LeaveType.sakit;
    if (normalized.contains('pulang')) return LeaveType.pulangCepat;
    if (normalized.contains('kegiatan') || normalized.contains('luar')) {
      return LeaveType.kegiatanLuar;
    }
    return LeaveType.izin;
  }
}

class AcademicEventInfo {
  final int id;
  final String title;
  final String category;
  final String categoryLabel;
  final bool isHoliday;
  final bool disableKbm;
  final bool requiresAttendance;
  final String? startDate;
  final String? endDate;
  final String? description;
  final bool isConfigured;
  final String? statusLabel;

  const AcademicEventInfo({
    this.id = 0,
    required this.title,
    required this.category,
    required this.categoryLabel,
    this.isHoliday = false,
    this.disableKbm = false,
    this.requiresAttendance = true,
    this.startDate,
    this.endDate,
    this.description,
    this.isConfigured = false,
    this.statusLabel,
  });

  /// Whether this academic event represents a PKL period.
  bool get isPkl {
    if (category.trim().toLowerCase() == 'pkl') return true;
    final upperLabel = categoryLabel.toUpperCase();
    final upperTitle = title.toUpperCase();
    return upperLabel.contains('PKL') ||
        upperLabel.contains('PRAKTIK KERJA LAPANGAN') ||
        upperTitle.contains('PKL') ||
        upperTitle.contains('PRAKTIK KERJA LAPANGAN');
  }

  factory AcademicEventInfo.unconfigured() {
    return const AcademicEventInfo(
      title: 'Informasi kalender belum tersedia.',
      category: 'unconfigured',
      categoryLabel: 'Kalender Akademik',
      isHoliday: false,
      disableKbm: false,
      requiresAttendance: false,
      isConfigured: false,
      statusLabel: 'Belum Dikonfigurasi',
    );
  }

  factory AcademicEventInfo.fromJson(Map<String, dynamic> json) {
    return AcademicEventInfo(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? 'Informasi kalender belum tersedia.').toString(),
      category: (json['category'] ?? 'kegiatan').toString(),
      categoryLabel:
          (json['category_label'] ?? 'Agenda Akademik').toString(),
      isHoliday: json['is_holiday'] == true,
      disableKbm: json['disable_kbm'] == true,
      requiresAttendance: json['requires_attendance'] != false,
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      description: json['description']?.toString(),
      isConfigured: json['is_configured'] != false,
      statusLabel: json['status_label']?.toString(),
    );
  }
}

class ReferenceOption {
  final int id;
  final String name;

  const ReferenceOption({
    required this.id,
    required this.name,
  });

  factory ReferenceOption.fromJson(Map<String, dynamic> json) {
    return ReferenceOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
    );
  }
}

class StudentAttendanceSummary {
  final String month;
  final int hadir;
  final int sakit;
  final int izin;
  final int alpa;
  final int total;
  final double? percentage;

  const StudentAttendanceSummary({
    this.month = '',
    this.hadir = 0,
    this.sakit = 0,
    this.izin = 0,
    this.alpa = 0,
    this.total = 0,
    this.percentage,
  });

  bool get hasData => total > 0;

  factory StudentAttendanceSummary.fromJson(Map<String, dynamic> json) {
    final int tot = (json['total'] as num?)?.toInt() ?? 0;
    final num? pctNum = json['percentage'] as num?;
    return StudentAttendanceSummary(
      month: (json['month'] ?? '').toString(),
      hadir: (json['hadir'] as num?)?.toInt() ?? 0,
      sakit: (json['sakit'] as num?)?.toInt() ?? 0,
      izin: (json['izin'] as num?)?.toInt() ?? 0,
      alpa: (json['alpa'] as num?)?.toInt() ?? 0,
      total: tot,
      percentage: tot > 0 ? (pctNum?.toDouble() ?? 0.0) : null,
    );
  }
}

class HomeroomAttendanceSummary {
  final String classroomName;
  final int hadir;
  final int sakit;
  final int izin;
  final int alpa;
  final int totalStudents;
  final double percentage;
  final int pendingCount;
  final List<ReferenceOption> classrooms;
  final int? selectedClassroomId;

  const HomeroomAttendanceSummary({
    this.classroomName = '-',
    this.hadir = 0,
    this.sakit = 0,
    this.izin = 0,
    this.alpa = 0,
    this.totalStudents = 0,
    this.percentage = 0.0,
    this.pendingCount = 0,
    this.classrooms = const [],
    this.selectedClassroomId,
  });

  factory HomeroomAttendanceSummary.fromDashboardJson(
    Map<String, dynamic> json,
  ) {
    final att = json['attendance_today'] is Map<String, dynamic>
        ? json['attendance_today'] as Map<String, dynamic>
        : <String, dynamic>{};
    final rawCls = json['classrooms'];
    final parsedCls = rawCls is List
        ? rawCls
            .map((c) => ReferenceOption.fromJson(c as Map<String, dynamic>))
            .toList()
        : const <ReferenceOption>[];
    return HomeroomAttendanceSummary(
      classroomName: (json['classroom_name'] ?? '-').toString(),
      hadir: (att['hadir'] as num?)?.toInt() ?? 0,
      sakit: (att['sakit'] as num?)?.toInt() ?? 0,
      izin: (att['izin'] as num?)?.toInt() ?? 0,
      alpa: (att['alpa'] as num?)?.toInt() ?? 0,
      totalStudents: (att['total_students'] as num?)?.toInt() ?? 0,
      percentage:
          (att['percentage'] as num? ?? att['precentage'] as num?)?.toDouble() ??
              0.0,
      pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
      classrooms: parsedCls,
      selectedClassroomId: (json['selected_classroom_id'] as num?)?.toInt(),
    );
  }
}

class HomeroomStudent {
  final String id;
  final String name;
  final String nisn;
  final String className;
  final int? classroomId;
  final int hadir;
  final int sakit;
  final int izin;
  final int alpa;
  final int total;
  final double? percentage;
  final AttendanceStatus todayStatus;
  final bool isAutoSynced;
  final String? leaveReason;

  const HomeroomStudent({
    required this.id,
    required this.name,
    required this.nisn,
    required this.className,
    this.classroomId,
    this.hadir = 0,
    this.sakit = 0,
    this.izin = 0,
    this.alpa = 0,
    this.total = 0,
    this.percentage,
    this.todayStatus = AttendanceStatus.hadir,
    this.isAutoSynced = false,
    this.leaveReason,
  });

  factory HomeroomStudent.fromJson(Map<String, dynamic> json) {
    final int tot = (json['total'] as num?)?.toInt() ?? 0;
    final num? pct = json['percentage'] as num? ?? json['precentage'] as num?;
    return HomeroomStudent(
      id: (json['id'] ?? '').toString(),
      name: (json['student_name'] ?? json['full_name'] ?? '-').toString(),
      nisn: (json['identity_number'] ?? json['nisn'] ?? '-').toString(),
      className: (json['classroom_name'] ?? '-').toString(),
      classroomId: json['classroom_id'] != null
          ? int.tryParse(json['classroom_id'].toString())
          : null,
      hadir: (json['hadir'] as num?)?.toInt() ?? 0,
      sakit: (json['sakit'] as num?)?.toInt() ?? 0,
      izin: (json['izin'] as num?)?.toInt() ?? 0,
      alpa: (json['alpa'] as num?)?.toInt() ?? 0,
      total: tot,
      percentage: tot > 0 ? (pct?.toDouble() ?? 0.0) : null,
      todayStatus: AttendanceStatus.fromString(json['today_status']?.toString()),
      isAutoSynced: json['is_auto_synced'] == true,
      leaveReason: json['leave_reason']?.toString(),
    );
  }
}

class UserProfile {
  final String id;
  final String name;
  final String username;
  final String identifier; // NISN or NIP
  final UserRole role;
  final String roleBadge; // Raw role name from backend
  final String className;
  final String assignment;
  final String email;
  final String phone;
  final String avatarUrl;
  final List<ReferenceOption> assignedClassrooms;

  const UserProfile({
    required this.id,
    required this.name,
    this.username = '',
    required this.identifier,
    required this.role,
    this.roleBadge = '',
    required this.className,
    this.assignment = '',
    required this.email,
    this.phone = '-',
    required this.avatarUrl,
    this.assignedClassrooms = const [],
  });

  UserProfile copyWith({
    String? id,
    String? name,
    String? username,
    String? identifier,
    UserRole? role,
    String? roleBadge,
    String? className,
    String? assignment,
    String? email,
    String? phone,
    String? avatarUrl,
    List<ReferenceOption>? assignedClassrooms,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      identifier: identifier ?? this.identifier,
      role: role ?? this.role,
      roleBadge: roleBadge ?? this.roleBadge,
      className: className ?? this.className,
      assignment: assignment ?? this.assignment,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      assignedClassrooms: assignedClassrooms ?? this.assignedClassrooms,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? json['role_badge'] ?? '').toString();
    final mappedRole = UserRole.fromApiRole(roleStr);
    final classroom = (json['classroom'] ?? '').toString().trim();
    final assignment =
        (json['assignment'] ?? json['penugasan'] ?? '').toString().trim();
    final effectiveClassOrAssignment = classroom.isNotEmpty
        ? classroom
        : (assignment.isNotEmpty ? assignment : roleStr);

    final rawClassrooms = json['classrooms'];
    final assignedClassrooms = rawClassrooms is List
        ? rawClassrooms
            .map((c) => ReferenceOption.fromJson(c as Map<String, dynamic>))
            .toList()
        : <ReferenceOption>[];

    return UserProfile(
      id: (json['id'] ?? '').toString(),
      name: (json['full_name'] ?? json['username'] ?? '-').toString(),
      username: (json['username'] ?? '').toString(),
      identifier:
          (json['identity_number'] ?? json['nisn_nip'] ?? '-').toString(),
      role: mappedRole,
      roleBadge: roleStr,
      className: effectiveClassOrAssignment.isNotEmpty
          ? effectiveClassOrAssignment
          : '-',
      assignment: assignment,
      email: (json['email'] ?? '-').toString(),
      phone: (json['phone'] ?? '-').toString(),
      avatarUrl: (json['profile_photo_url'] ?? '').toString(),
      assignedClassrooms: assignedClassrooms,
    );
  }
}

class StudentAttendance {
  final String id;
  final int? studentId;
  final String studentName;
  final String nisn;
  final String className;
  final AttendanceStatus status;
  final bool isAutoSynced;
  final String? leaveReason;
  final String? notes;
  final DateTime date;
  final String time;
  final String subject;
  final String teacherName;

  const StudentAttendance({
    required this.id,
    this.studentId,
    required this.studentName,
    required this.nisn,
    required this.className,
    required this.status,
    this.isAutoSynced = false,
    this.leaveReason,
    this.notes,
    required this.date,
    required this.time,
    required this.subject,
    required this.teacherName,
  });

  StudentAttendance copyWith({
    String? id,
    int? studentId,
    String? studentName,
    String? nisn,
    String? className,
    AttendanceStatus? status,
    bool? isAutoSynced,
    String? leaveReason,
    String? notes,
    DateTime? date,
    String? time,
    String? subject,
    String? teacherName,
  }) {
    return StudentAttendance(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      nisn: nisn ?? this.nisn,
      className: className ?? this.className,
      status: status ?? this.status,
      isAutoSynced: isAutoSynced ?? this.isAutoSynced,
      leaveReason: leaveReason ?? this.leaveReason,
      notes: notes ?? this.notes,
      date: date ?? this.date,
      time: time ?? this.time,
      subject: subject ?? this.subject,
      teacherName: teacherName ?? this.teacherName,
    );
  }

  factory StudentAttendance.fromHistoryJson(
    Map<String, dynamic> json, {
    String fallbackStudentName = '',
    String fallbackNisn = '',
    String fallbackClassName = '',
  }) {
    final startTime = (json['start_time'] ?? '').toString();
    final endTime = (json['end_time'] ?? '').toString();
    final timeStr = startTime.isNotEmpty && endTime.isNotEmpty
        ? '${startTime.length >= 5 ? startTime.substring(0, 5) : startTime} - ${endTime.length >= 5 ? endTime.substring(0, 5) : endTime} WIB'
        : (startTime.isNotEmpty ? '$startTime WIB' : '-');
    return StudentAttendance(
      id: (json['id'] ?? '').toString(),
      studentName:
          (json['student_name'] ?? fallbackStudentName).toString(),
      nisn: (json['identity_number'] ?? fallbackNisn).toString(),
      className:
          (json['classroom_name'] ?? fallbackClassName).toString(),
      status: AttendanceStatus.fromString(json['status']?.toString()),
      leaveReason: json['notes']?.toString(),
      notes: json['notes']?.toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      time: timeStr,
      subject: (json['subject_name'] ?? '-').toString(),
      teacherName: (json['teacher_name'] ?? '-').toString(),
    );
  }

  factory StudentAttendance.fromScheduleRosterJson(
    Map<String, dynamic> json, {
    String className = '-',
    String subjectName = '-',
    String teacherName = '-',
  }) {
    final hasApprovedLeave = json['has_approved_leave'] == true;
    final leaveReason = json['leave_reason']?.toString();
    AttendanceStatus initialStatus = AttendanceStatus.hadir;
    if (hasApprovedLeave) {
      if ((leaveReason ?? '').toLowerCase().contains('sakit')) {
        initialStatus = AttendanceStatus.sakit;
      } else {
        initialStatus = AttendanceStatus.izin;
      }
    }
    return StudentAttendance(
      id: (json['id'] ?? '').toString(),
      studentId: (json['id'] as num?)?.toInt(),
      studentName: (json['full_name'] ?? '-').toString(),
      nisn: (json['identity_number'] ?? '-').toString(),
      className: className,
      status: initialStatus,
      isAutoSynced: hasApprovedLeave,
      leaveReason: leaveReason,
      notes: leaveReason,
      date: DateTime.now(),
      time: '-',
      subject: subjectName,
      teacherName: teacherName,
    );
  }

  factory StudentAttendance.fromJournalAttendanceJson(
    Map<String, dynamic> json, {
    String className = '-',
    String subjectName = '-',
    String teacherName = '-',
    DateTime? date,
  }) {
    final studentId = (json['student_id'] as num?)?.toInt() ??
        int.tryParse((json['student_id'] ?? '').toString());
    final noteStr = json['notes']?.toString();
    return StudentAttendance(
      id: (json['id'] ?? studentId ?? '').toString(),
      studentId: studentId,
      studentName: (json['student_name'] ?? json['full_name'] ?? '-').toString(),
      nisn: (json['identity_number'] ?? '-').toString(),
      className: className,
      status: AttendanceStatus.fromString(json['status']?.toString()),
      isAutoSynced: false,
      leaveReason: noteStr,
      notes: noteStr,
      date: date ?? DateTime.now(),
      time: '-',
      subject: subjectName,
      teacherName: teacherName,
    );
  }
}

class LeaveRequest {
  final String id;
  final String studentName;
  final String nisn;
  final String className;
  final String? studentPhone;
  final DateTime startDate;
  final DateTime endDate;
  final LeaveType type;
  final String? leaveTime;
  final String reason;
  final String? documentPath;
  final List<String> documentPaths;
  final String? documentName;
  final LeaveStatus status;
  final String? rejectReason;
  final DateTime submittedAt;
  final String verifiedBy;

  const LeaveRequest({
    required this.id,
    required this.studentName,
    required this.nisn,
    required this.className,
    this.studentPhone,
    required this.startDate,
    required this.endDate,
    required this.type,
    this.leaveTime,
    required this.reason,
    this.documentPath,
    this.documentPaths = const [],
    this.documentName,
    this.status = LeaveStatus.pending,
    this.rejectReason,
    required this.submittedAt,
    this.verifiedBy = '',
  });

  List<String> get allDocumentUrls {
    if (documentPaths.isNotEmpty) return documentPaths;
    if (documentPath != null && documentPath!.isNotEmpty) {
      return [documentPath!];
    }
    return const [];
  }

  String? get rejectionNote => rejectReason;

  LeaveRequest copyWith({
    String? studentName,
    String? nisn,
    String? className,
    String? studentPhone,
    LeaveStatus? status,
    String? rejectReason,
    String? verifiedBy,
    String? documentPath,
    List<String>? documentPaths,
    String? documentName,
  }) {
    return LeaveRequest(
      id: id,
      studentName: studentName ?? this.studentName,
      nisn: nisn ?? this.nisn,
      className: className ?? this.className,
      studentPhone: studentPhone ?? this.studentPhone,
      startDate: startDate,
      endDate: endDate,
      type: type,
      leaveTime: leaveTime,
      reason: reason,
      documentPath: documentPath ?? this.documentPath,
      documentPaths: documentPaths ?? this.documentPaths,
      documentName: documentName ?? this.documentName,
      status: status ?? this.status,
      rejectReason: rejectReason ?? this.rejectReason,
      submittedAt: submittedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
    );
  }

  factory LeaveRequest.fromJson(
    Map<String, dynamic> json, {
    String fallbackStudentName = '-',
    String fallbackNisn = '-',
    String fallbackClass = '-',
  }) {
    final studentMap = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : null;
    final leaveInfoMap = json['leave_info'] is Map<String, dynamic>
        ? json['leave_info'] as Map<String, dynamic>
        : json;

    final rawUrls = leaveInfoMap['attachment_urls'] ?? json['attachment_urls'];
    final parsedUrls = rawUrls is List
        ? rawUrls
            .map((e) => e?.toString() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final attachmentUrl =
        (leaveInfoMap['attachment_url'] ?? json['attachment_url'])?.toString() ??
            (parsedUrls.isNotEmpty ? parsedUrls.first : null);
    if (parsedUrls.isEmpty && attachmentUrl != null && attachmentUrl.isNotEmpty) {
      parsedUrls.add(attachmentUrl);
    }

    return LeaveRequest(
      id: (json['id'] ?? '').toString(),
      studentName: (json['student_name'] ??
              studentMap?['full_name'] ??
              fallbackStudentName)
          .toString(),
      nisn: (json['identity_number'] ??
              studentMap?['identity_number'] ??
              fallbackNisn)
          .toString(),
      className: (json['classroom'] ??
              studentMap?['classroom'] ??
              fallbackClass)
          .toString(),
      studentPhone: (studentMap?['phone'] ?? json['student_phone'])?.toString(),
      startDate: DateTime.tryParse(
            (leaveInfoMap['start_date'] ?? json['start_date'] ?? '').toString(),
          ) ??
          DateTime.now(),
      endDate: DateTime.tryParse(
            (leaveInfoMap['end_date'] ?? json['end_date'] ?? '').toString(),
          ) ??
          DateTime.now(),
      type: LeaveType.fromString(
        (leaveInfoMap['reason_type'] ?? json['reason_type'])?.toString(),
      ),
      leaveTime: (leaveInfoMap['leave_time'] ?? json['leave_time'])?.toString(),
      reason:
          (leaveInfoMap['description'] ?? json['description'] ?? '').toString(),
      documentPath: attachmentUrl,
      documentPaths: parsedUrls,
      documentName:
          attachmentUrl != null && attachmentUrl.isNotEmpty
              ? p.url.basename(Uri.tryParse(attachmentUrl)?.path ?? attachmentUrl)
              : null,
      status: LeaveStatus.fromString(
        (leaveInfoMap['status'] ?? json['status'])?.toString(),
      ),
      rejectReason:
          (leaveInfoMap['rejection_note'] ?? json['rejection_note'])
              ?.toString(),
      submittedAt: DateTime.tryParse(
            (json['submitted_at'] ?? json['created_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      verifiedBy:
          (leaveInfoMap['verified_by'] ?? json['verified_by'] ?? '').toString(),
    );
  }
}

class TeachingSchedule {
  final String id;
  final String day;
  final String startTime;
  final String endTime;
  final String className;
  final String roomName;
  final String subjectName;
  final CycleType cycle;
  final String teacherName;
  final bool hasJournal;
  final bool? canFillOverride;
  final bool isFuture;
  final bool isExpired;
  final bool isInactiveCycle;
  final bool isKbmDisabled;
  final String? kbmDisabledBadgeLabel;
  final String? kbmDisabledTitle;
  final String? targetDate;
  final String? targetDateFormatted;
  final String? status;
  final String? statusLabel;

  const TeachingSchedule({
    required this.id,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.className,
    required this.roomName,
    required this.subjectName,
    required this.cycle,
    required this.teacherName,
    this.hasJournal = false,
    this.canFillOverride,
    this.isFuture = false,
    this.isExpired = false,
    this.isInactiveCycle = false,
    this.isKbmDisabled = false,
    this.kbmDisabledBadgeLabel,
    this.kbmDisabledTitle,
    this.targetDate,
    this.targetDateFormatted,
    this.status,
    this.statusLabel,
  });

  static int? dayIndex(String dayName) =>
      switch (dayName.trim().toLowerCase()) {
        'senin' => DateTime.monday,
        'selasa' => DateTime.tuesday,
        'rabu' => DateTime.wednesday,
        'kamis' => DateTime.thursday,
        'jumat' => DateTime.friday,
        'sabtu' => DateTime.saturday,
        'minggu' => DateTime.sunday,
        _ => null,
      };

  static String indonesianDayName(DateTime date) => switch (date.weekday) {
        DateTime.monday => 'Senin',
        DateTime.tuesday => 'Selasa',
        DateTime.wednesday => 'Rabu',
        DateTime.thursday => 'Kamis',
        DateTime.friday => 'Jumat',
        DateTime.saturday => 'Sabtu',
        _ => 'Minggu',
      };

  static DateTime resolveTargetDateForDay(String dayName, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final mondayOffset = today.weekday - DateTime.monday;
    final currentWeekMonday = today.subtract(Duration(days: mondayOffset));
    final weekStart = today.weekday >= DateTime.saturday
        ? currentWeekMonday.add(const Duration(days: 7))
        : currentWeekMonday;
    final targetIdx = dayIndex(dayName) ?? DateTime.monday;
    return weekStart.add(Duration(days: targetIdx - 1));
  }

  static String formatShortIndonesianDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dd = date.day.toString().padLeft(2, '0');
    final mmm = months[(date.month - 1).clamp(0, 11)];
    return '$dd $mmm ${date.year}';
  }

  bool isCycleActive(CycleType activeCycle) {
    if (isInactiveCycle) return false;
    return cycle == activeCycle;
  }

  bool isFutureSchedule({DateTime? now}) {
    if (isFuture) return true;
    if (canFillOverride == true) return false;
    final idx = dayIndex(day);
    if (idx == null) return false;
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = resolveTargetDateForDay(day, now: current);
    return target.isAfter(today);
  }

  bool isExpiredSchedule({DateTime? now}) {
    if (hasJournal || isKbmDisabled) return false;
    if (isExpired) return true;
    if (canFillOverride == true) return false;
    final idx = dayIndex(day);
    if (idx == null) return false;
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = resolveTargetDateForDay(day, now: current);
    return target.isBefore(today);
  }

  bool canFillJournal({
    required CycleType activeCycle,
    DateTime? now,
    bool allowWithoutDayMatch = false,
  }) {
    if (hasJournal || isKbmDisabled) return false;
    if (!isCycleActive(activeCycle)) return false;
    if (canFillOverride != null) return canFillOverride!;
    if (isFuture || isExpired) return false;
    if (allowWithoutDayMatch) return true;
    final current = now ?? DateTime.now();
    final todayName = indonesianDayName(current);
    return day.trim().toLowerCase() == todayName.toLowerCase();
  }

  String resolvedTargetDateLabel({DateTime? now}) {
    if (targetDateFormatted != null && targetDateFormatted!.trim().isNotEmpty) {
      return targetDateFormatted!.trim();
    }
    return formatShortIndonesianDate(resolveTargetDateForDay(day, now: now));
  }

  static int? parseTimeToMinutes(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return null;
    if (cleaned.split(':') case [final rawHour, final rawMinute, ...]) {
      final hour = int.tryParse(rawHour.trim());
      final minute = int.tryParse(rawMinute.trim());
      if (hour == null || minute == null) return null;
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
      return hour * 60 + minute;
    }
    return null;
  }

  bool isOngoingAt(DateTime now) {
    if (isKbmDisabled) return false;
    final startMinutes = parseTimeToMinutes(startTime);
    final endMinutes = parseTimeToMinutes(endTime);
    if (startMinutes == null || endMinutes == null) return false;
    if (endMinutes <= startMinutes) return false;
    final nowMinutes = now.hour * 60 + now.minute;
    return nowMinutes >= startMinutes && nowMinutes < endMinutes;
  }

  TeachingSchedule copyWith({
    String? id,
    String? day,
    String? startTime,
    String? endTime,
    String? className,
    String? roomName,
    String? subjectName,
    CycleType? cycle,
    String? teacherName,
    bool? hasJournal,
    bool? canFillOverride,
    bool? isFuture,
    bool? isExpired,
    bool? isInactiveCycle,
    bool? isKbmDisabled,
    String? kbmDisabledBadgeLabel,
    String? kbmDisabledTitle,
    String? targetDate,
    String? targetDateFormatted,
    String? status,
    String? statusLabel,
  }) {
    return TeachingSchedule(
      id: id ?? this.id,
      day: day ?? this.day,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      className: className ?? this.className,
      roomName: roomName ?? this.roomName,
      subjectName: subjectName ?? this.subjectName,
      cycle: cycle ?? this.cycle,
      teacherName: teacherName ?? this.teacherName,
      hasJournal: hasJournal ?? this.hasJournal,
      canFillOverride: canFillOverride ?? this.canFillOverride,
      isFuture: isFuture ?? this.isFuture,
      isExpired: isExpired ?? this.isExpired,
      isInactiveCycle: isInactiveCycle ?? this.isInactiveCycle,
      isKbmDisabled: isKbmDisabled ?? this.isKbmDisabled,
      kbmDisabledBadgeLabel:
          kbmDisabledBadgeLabel ?? this.kbmDisabledBadgeLabel,
      kbmDisabledTitle: kbmDisabledTitle ?? this.kbmDisabledTitle,
      targetDate: targetDate ?? this.targetDate,
      targetDateFormatted: targetDateFormatted ?? this.targetDateFormatted,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
    );
  }

  factory TeachingSchedule.fromJson(
    Map<String, dynamic> json, {
    String fallbackTeacher = '-',
    String fallbackDay = '-',
    CycleType fallbackCycle = CycleType.putaran1,
  }) {
    String trimTime(String raw) {
      if (raw.length >= 5) return raw.substring(0, 5);
      return raw;
    }

    return TeachingSchedule(
      id: (json['id'] ?? '').toString(),
      day: (json['day_of_week'] ?? fallbackDay).toString(),
      startTime: trimTime((json['start_time'] ?? '').toString()),
      endTime: trimTime((json['end_time'] ?? '').toString()),
      className: (json['classroom_name'] ?? '-').toString(),
      roomName: (json['room_name'] ?? '-').toString(),
      subjectName: (json['subject_name'] ?? '-').toString(),
      cycle: json['cycle_type'] != null
          ? CycleType.fromString(json['cycle_type'].toString())
          : fallbackCycle,
      teacherName: (json['teacher_name'] ?? fallbackTeacher).toString(),
      hasJournal: json['has_journal'] == true,
      canFillOverride: json['can_fill'] is bool ? json['can_fill'] as bool : null,
      isFuture: json['is_future'] == true,
      isExpired: json['is_expired'] == true,
      isInactiveCycle: json['is_inactive_cycle'] == true,
      isKbmDisabled: json['is_kbm_disabled'] == true,
      kbmDisabledBadgeLabel: json['kbm_disabled_reason'] is Map
          ? (json['kbm_disabled_reason']['badge_label'])?.toString()
          : null,
      kbmDisabledTitle: json['kbm_disabled_reason'] is Map
          ? (json['kbm_disabled_reason']['title'])?.toString()
          : null,
      targetDate: json['target_date']?.toString(),
      targetDateFormatted: json['target_date_formatted']?.toString(),
      status: json['status']?.toString(),
      statusLabel: json['status_label']?.toString(),
    );
  }
}

class DelayedJournalAlert {
  final String scheduleId;
  final String subjectName;
  final String className;
  final String roomName;
  final String timeSlot;
  final int minutesLate;
  final String message;

  String get classroomName => className;

  const DelayedJournalAlert({
    required this.scheduleId,
    required this.subjectName,
    this.className = '-',
    this.roomName = '-',
    this.timeSlot = '',
    this.minutesLate = 30,
    required this.message,
  });

  factory DelayedJournalAlert.fromJson(Map<String, dynamic> json) {
    return DelayedJournalAlert(
      scheduleId: (json['schedule_id'] ?? '').toString(),
      subjectName: (json['subject_name'] ?? '-').toString(),
      className: (json['classroom_name'] ?? '-').toString(),
      roomName: (json['room_name'] ?? '-').toString(),
      timeSlot: (json['time_slot'] ?? '').toString(),
      minutesLate: (json['minutes_late'] as num?)?.toInt() ?? 30,
      message: (json['message'] ?? 'Jurnal mengajar belum diisi').toString(),
    );
  }
}

class TeachingJournal {
  final String id;
  final String scheduleId;
  final DateTime date;
  final String timeSlot;
  final String className;
  final String roomName;
  final String subjectName;
  final String teacherName;
  final String topic;
  final String? notes;
  final String? photoUrl;
  final List<String> photoUrls;
  final CycleType cycle;
  final int totalStudents;
  final int presentCount;
  final int permissionCount;
  final int sickCount;
  final int absentCount;
  final List<StudentAttendance> attendances;

  const TeachingJournal({
    required this.id,
    required this.scheduleId,
    required this.date,
    required this.timeSlot,
    required this.className,
    this.roomName = '-',
    required this.subjectName,
    required this.teacherName,
    required this.topic,
    this.notes,
    this.photoUrl,
    this.photoUrls = const [],
    this.cycle = CycleType.putaran1,
    required this.totalStudents,
    required this.presentCount,
    this.permissionCount = 0,
    this.sickCount = 0,
    this.absentCount = 0,
    this.attendances = const [],
  });

  List<String> get allPhotoUrls {
    if (photoUrls.isNotEmpty) return photoUrls;
    if (photoUrl != null && photoUrl!.isNotEmpty) return [photoUrl!];
    return const [];
  }

  factory TeachingJournal.fromJson(
    Map<String, dynamic> json, {
    String teacherName = '-',
  }) {
    final total = (json['attendance_count'] as num?)?.toInt() ?? 0;
    final present = (json['present_count'] as num?)?.toInt() ?? 0;
    final izin = (json['permission_count'] as num?)?.toInt() ?? 0;
    final sakit = (json['sick_count'] as num?)?.toInt() ?? 0;
    final alpa = (json['absent_count'] as num?)?.toInt() ??
        (total - present - izin - sakit).clamp(0, total);
    final parsedDate =
        DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now();
    final className = (json['classroom_name'] ?? '-').toString();
    final subjectName = (json['subject_name'] ?? '-').toString();
    final rawAttendances = json['attendances'];
    final parsedAttendances = rawAttendances is List
        ? rawAttendances
            .whereType<Map<String, dynamic>>()
            .map(
              (a) => StudentAttendance.fromJournalAttendanceJson(
                a,
                className: className,
                subjectName: subjectName,
                teacherName: teacherName,
                date: parsedDate,
              ),
            )
            .toList()
        : const <StudentAttendance>[];
    final rawPhotoUrls = json['activity_photo_urls'];
    final parsedPhotoUrls = rawPhotoUrls is List
        ? rawPhotoUrls
            .map((e) => e?.toString() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final singlePhotoUrl = json['activity_photo_url']?.toString() ??
        (parsedPhotoUrls.isNotEmpty ? parsedPhotoUrls.first : null);
    if (parsedPhotoUrls.isEmpty &&
        singlePhotoUrl != null &&
        singlePhotoUrl.isNotEmpty) {
      parsedPhotoUrls.add(singlePhotoUrl);
    }
    return TeachingJournal(
      id: (json['id'] ?? '').toString(),
      scheduleId: (json['schedule_id'] ?? '').toString(),
      date: parsedDate,
      timeSlot: (json['time_slot'] ?? '').toString(),
      className: className,
      roomName: (json['room_name'] ?? '-').toString(),
      subjectName: subjectName,
      teacherName: teacherName,
      topic: (json['teaching_material'] ?? '').toString(),
      notes: json['notes']?.toString(),
      photoUrl: singlePhotoUrl,
      photoUrls: parsedPhotoUrls,
      cycle: CycleType.fromString(json['cycle_type']?.toString()),
      totalStudents: total,
      presentCount: present,
      permissionCount: izin,
      sickCount: sakit,
      absentCount: alpa,
      attendances: parsedAttendances,
    );
  }
}


class PklPendingDate {
  final String date;
  final String dateLabel;
  final String? deadlineAt;
  final String deadlineLabel;

  const PklPendingDate({
    required this.date,
    required this.dateLabel,
    this.deadlineAt,
    required this.deadlineLabel,
  });

  factory PklPendingDate.fromJson(Map<String, dynamic> json) {
    return PklPendingDate(
      date: (json['date'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? json['date'] ?? '').toString(),
      deadlineAt: json['deadline_at']?.toString(),
      deadlineLabel: (json['deadline_label'] ?? '').toString(),
    );
  }
}

class PklStatus {
  final bool isActive;
  final bool isPklToday;
  final bool isMandatoryToday;
  final bool isWeekendOptional;
  final int? eventId;
  final String? eventTitle;
  final String? startDate;
  final String? endDate;
  final bool hasFilledToday;
  final bool canFillToday;
  final bool hasUnfilledYesterday;
  final List<PklPendingDate> pendingDates;
  final String? deadlineAt;
  final String? deadlineLabel;
  final int filledCount;
  final String? lastWorkplaceName;

  const PklStatus({
    this.isActive = false,
    this.isPklToday = false,
    this.isMandatoryToday = false,
    this.isWeekendOptional = false,
    this.eventId,
    this.eventTitle,
    this.startDate,
    this.endDate,
    this.hasFilledToday = false,
    this.canFillToday = false,
    this.hasUnfilledYesterday = false,
    this.pendingDates = const [],
    this.deadlineAt,
    this.deadlineLabel,
    this.filledCount = 0,
    this.lastWorkplaceName,
  });

  factory PklStatus.inactive() => const PklStatus();

  factory PklStatus.fromJson(Map<String, dynamic> json) {
    final rawPending = json['pending_dates'];
    final parsedPending = rawPending is List
        ? rawPending
            .whereType<Map<String, dynamic>>()
            .map(PklPendingDate.fromJson)
            .toList()
        : const <PklPendingDate>[];

    return PklStatus(
      isActive: json['is_active'] == true,
      isPklToday: json['is_pkl_today'] == true,
      isMandatoryToday: json['is_mandatory_today'] == true,
      isWeekendOptional: json['is_weekend_optional'] == true,
      eventId: (json['event_id'] as num?)?.toInt(),
      eventTitle: json['event_title']?.toString(),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      hasFilledToday: json['has_filled_today'] == true,
      canFillToday: json['can_fill_today'] == true,
      hasUnfilledYesterday: json['has_unfilled_yesterday'] == true,
      pendingDates: parsedPending,
      deadlineAt: json['deadline_at']?.toString(),
      deadlineLabel: json['deadline_label']?.toString(),
      filledCount: (json['filled_count'] as num?)?.toInt() ?? 0,
      lastWorkplaceName: json['last_workplace_name']?.toString(),
    );
  }
}

class PklJournal {
  final String id;
  final int? studentId;
  final String? studentName;
  final String? studentIdentifier;
  final String date;
  final String dateFormatted;
  final String status;
  final String? workMode;
  final String validationStatus;
  final String? validatedByName;
  final DateTime? validatedAt;
  final bool? serverCanEdit;
  final int? dudiId;
  final String? workplaceName;
  final String activityDescription;
  final String? notes;
  final String? photoUrl;
  final List<String> photoUrls;
  final String? classroomName;
  final String? eventTitle;
  final DateTime? submittedAt;

  const PklJournal({
    required this.id,
    this.studentId,
    this.studentName,
    this.studentIdentifier,
    required this.date,
    required this.dateFormatted,
    required this.status,
    this.workMode,
    this.validationStatus = 'pending',
    this.validatedByName,
    this.validatedAt,
    this.serverCanEdit,
    this.dudiId,
    this.workplaceName,
    required this.activityDescription,
    this.notes,
    this.photoUrl,
    this.photoUrls = const [],
    this.classroomName,
    this.eventTitle,
    this.submittedAt,
  });

  bool get canEditNow {
    if (validationStatus == 'approved') return false;
    if (serverCanEdit != null) return serverCanEdit!;
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return false;
    final deadline = DateTime(parsed.year, parsed.month, parsed.day + 1, 23, 59, 59);
    return !DateTime.now().isAfter(deadline);
  }

  List<String> get allPhotoUrls {
    if (photoUrls.isNotEmpty) return photoUrls;
    if (photoUrl != null && photoUrl!.isNotEmpty) return [photoUrl!];
    return const [];
  }

  factory PklJournal.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['date'] ?? '').toString();
    final rawPhotoUrls = json['activity_photo_urls'];
    final parsedPhotoUrls = rawPhotoUrls is List
        ? rawPhotoUrls
            .map((e) => e?.toString() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final singlePhotoUrl = json['activity_photo_url']?.toString() ??
        (parsedPhotoUrls.isNotEmpty ? parsedPhotoUrls.first : null);
    if (parsedPhotoUrls.isEmpty &&
        singlePhotoUrl != null &&
        singlePhotoUrl.isNotEmpty) {
      parsedPhotoUrls.add(singlePhotoUrl);
    }
    return PklJournal(
      id: (json['id'] ?? '').toString(),
      studentId: (json['student_id'] as num?)?.toInt(),
      studentName: json['student_name']?.toString(),
      studentIdentifier: json['student_identifier']?.toString(),
      date: rawDate,
      dateFormatted: (json['date_formatted'] ?? rawDate).toString(),
      status: (json['status'] ?? 'Hadir').toString(),
      workMode: json['work_mode']?.toString(),
      validationStatus: (json['validation_status'] ?? 'pending').toString(),
      validatedByName: json['validated_by_name']?.toString(),
      validatedAt: json['validated_at'] != null
          ? DateTime.tryParse(json['validated_at'].toString())
          : null,
      serverCanEdit: json['can_edit'] is bool ? json['can_edit'] as bool : null,
      dudiId: (json['dudi_id'] as num?)?.toInt(),
      workplaceName: (json['workplace_name'] ?? json['dudi_name'])?.toString(),
      activityDescription: (json['activity_description'] ?? '').toString(),
      notes: json['notes']?.toString(),
      photoUrl: singlePhotoUrl,
      photoUrls: parsedPhotoUrls,
      classroomName: json['classroom_name']?.toString(),
      eventTitle: json['event_title']?.toString(),
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'].toString())
          : null,
    );
  }
}

class IndustryDudi {
  final int id;
  final String? code;
  final String name;
  final String? address;
  final String? phone;
  final String? contactPerson;
  final bool isActive;

  const IndustryDudi({
    required this.id,
    this.code,
    required this.name,
    this.address,
    this.phone,
    this.contactPerson,
    this.isActive = true,
  });

  factory IndustryDudi.fromJson(Map<String, dynamic> json) {
    return IndustryDudi(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString(),
      name: (json['name'] ?? '-').toString(),
      address: json['address']?.toString(),
      phone: json['phone']?.toString(),
      contactPerson: json['contact_person']?.toString(),
      isActive: json['is_active'] != false,
    );
  }
}

class IndustryDashboardSummary {
  final int totalStudents;
  final int pendingJournals;
  final int approvedJournals;
  final int rejectedJournals;
  final int todaySubmittedCount;
  final int todayHadir;
  final int todayIzin;
  final int todaySakit;
  final int assessedStudents;
  final int unassessedStudents;

  const IndustryDashboardSummary({
    this.totalStudents = 0,
    this.pendingJournals = 0,
    this.approvedJournals = 0,
    this.rejectedJournals = 0,
    this.todaySubmittedCount = 0,
    this.todayHadir = 0,
    this.todayIzin = 0,
    this.todaySakit = 0,
    this.assessedStudents = 0,
    this.unassessedStudents = 0,
  });

  factory IndustryDashboardSummary.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) => (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
    return IndustryDashboardSummary(
      totalStudents: parseInt(json['total_students']),
      pendingJournals: parseInt(json['pending_journals']),
      approvedJournals: parseInt(json['approved_journals']),
      rejectedJournals: parseInt(json['rejected_journals']),
      todaySubmittedCount: parseInt(json['today_submitted_count']),
      todayHadir: parseInt(json['today_hadir']),
      todayIzin: parseInt(json['today_izin']),
      todaySakit: parseInt(json['today_sakit']),
      assessedStudents: parseInt(json['assessed_students']),
      unassessedStudents: parseInt(json['unassessed_students']),
    );
  }
}

class PklAssessmentModel {
  static const List<Map<String, String>> learningObjectives = [
    {
      'number': '1',
      'shortTitle': 'Soft Skills Dunia Kerja',
      'title': 'Menerapkan soft skills yang dibutuhkan dalam dunia kerja (tempat PKL)',
    },
    {
      'number': '2',
      'shortTitle': 'Norma, POS & K3LH',
      'title': 'Menerapkan norma, POS dan K3LH yang ada pada dunia kerja (tempat PKL)',
    },
    {
      'number': '3',
      'shortTitle': 'Kompetensi Teknis Sekolah',
      'title': 'Menerapkan kompetensi teknis yang sudah dipelajari di sekolah pada dunia kerja (tempat PKL)',
    },
    {
      'number': '4',
      'shortTitle': 'Kompetensi Teknis Baru',
      'title': 'Menerapkan kompetensi teknis baru atau kompetensi teknis yang belum tuntas dipelajari konsentrasi keahlian',
    },
    {
      'number': '5',
      'shortTitle': 'Alur Bisnis Dunia Kerja',
      'title': 'Memahami alur bisnis dunia kerja tempat PKL',
    },
  ];

  final int id;
  final int pklPlacementId;
  final String instructorName;
  final int disciplineScore;
  final String? tp1Description;
  final int teamworkScore;
  final String? tp2Description;
  final int initiativeScore;
  final String? tp3Description;
  final int responsibilityScore;
  final String? tp4Description;
  final int technicalScore;
  final String? tp5Description;
  final double finalScore;
  final String predicate;
  final String? industryNotes;
  final DateTime? assessedAt;

  const PklAssessmentModel({
    required this.id,
    required this.pklPlacementId,
    required this.instructorName,
    required this.disciplineScore,
    this.tp1Description,
    required this.teamworkScore,
    this.tp2Description,
    required this.initiativeScore,
    this.tp3Description,
    required this.responsibilityScore,
    this.tp4Description,
    required this.technicalScore,
    this.tp5Description,
    required this.finalScore,
    required this.predicate,
    this.industryNotes,
    this.assessedAt,
  });

  static String resolvePredicate(double score) {
    if (score >= 91) return 'Sangat Kompeten';
    if (score >= 75) return 'Kompeten';
    if (score >= 61) return 'Cukup Kompeten';
    return 'Belum Kompeten';
  }

  static Color resolvePredicateColor(String predicate) {
    final lower = predicate.toLowerCase();
    if (lower.contains('sangat kompeten')) return AppColors.statusApprovedText;
    if (lower.contains('cukup kompeten')) return AppColors.statusPendingText;
    if (lower.contains('belum kompeten')) return AppColors.statusRejectedText;
    return AppColors.primaryBlue;
  }

  static Color resolvePredicateBgColor(String predicate) {
    final lower = predicate.toLowerCase();
    if (lower.contains('sangat kompeten')) return AppColors.statusApprovedBg;
    if (lower.contains('cukup kompeten')) return AppColors.statusPendingBg;
    if (lower.contains('belum kompeten')) return AppColors.statusRejectedBg;
    return AppColors.lightBlueBg;
  }

  factory PklAssessmentModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) => (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
    double parseDouble(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0.0;

    return PklAssessmentModel(
      id: parseInt(json['id']),
      pklPlacementId: parseInt(json['pkl_placement_id']),
      instructorName: (json['instructor_name'] ?? '-').toString(),
      disciplineScore: parseInt(json['discipline_score']),
      tp1Description: json['tp1_description']?.toString(),
      teamworkScore: parseInt(json['teamwork_score']),
      tp2Description: json['tp2_description']?.toString(),
      initiativeScore: parseInt(json['initiative_score']),
      tp3Description: json['tp3_description']?.toString(),
      responsibilityScore: parseInt(json['responsibility_score']),
      tp4Description: json['tp4_description']?.toString(),
      technicalScore: parseInt(json['technical_score']),
      tp5Description: json['tp5_description']?.toString(),
      finalScore: parseDouble(json['final_score']),
      predicate: (json['predicate'] ?? 'Belum Kompeten').toString(),
      industryNotes: json['industry_notes']?.toString(),
      assessedAt: json['assessed_at'] != null
          ? DateTime.tryParse(json['assessed_at'].toString())
          : null,
    );
  }
}

class IndustryPlacement {
  final int id;
  final int studentId;
  final String studentName;
  final String studentIdentifier;
  final String classroomName;
  final int dudiId;
  final String dudiName;
  final String supervisorTeacherName;
  final String? startDate;
  final String? endDate;
  final String status;
  final int totalJournals;
  final int hadirCount;
  final int izinCount;
  final int sakitCount;
  final int pendingJournalsCount;
  final PklAssessmentModel? assessment;

  const IndustryPlacement({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentIdentifier,
    required this.classroomName,
    required this.dudiId,
    required this.dudiName,
    required this.supervisorTeacherName,
    this.startDate,
    this.endDate,
    this.status = 'Aktif',
    this.totalJournals = 0,
    this.hadirCount = 0,
    this.izinCount = 0,
    this.sakitCount = 0,
    this.pendingJournalsCount = 0,
    this.assessment,
  });

  bool get isAssessed => assessment != null;

  factory IndustryPlacement.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) => (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
    final stats = json['journal_stats'] is Map<String, dynamic>
        ? json['journal_stats'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return IndustryPlacement(
      id: parseInt(json['id']),
      studentId: parseInt(json['student_id']),
      studentName: (json['student_name'] ?? 'Siswa').toString(),
      studentIdentifier: (json['student_identifier'] ?? '-').toString(),
      classroomName: (json['classroom_name'] ?? '-').toString(),
      dudiId: parseInt(json['dudi_id']),
      dudiName: (json['dudi_name'] ?? '-').toString(),
      supervisorTeacherName:
          (json['supervisor_teacher_name'] ?? '-').toString(),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      status: (json['status'] ?? 'Aktif').toString(),
      totalJournals: parseInt(stats['total']),
      hadirCount: parseInt(stats['hadir']),
      izinCount: parseInt(stats['izin']),
      sakitCount: parseInt(stats['sakit']),
      pendingJournalsCount: parseInt(stats['pending']),
      assessment: json['assessment'] is Map<String, dynamic>
          ? PklAssessmentModel.fromJson(
              json['assessment'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

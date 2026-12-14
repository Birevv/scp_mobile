class MonthPeriodOption {
  final int? month;
  final int? year;
  final String label;

  const MonthPeriodOption({
    this.month,
    this.year,
    required this.label,
  });

  bool get isAll => month == null && year == null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthPeriodOption &&
        other.month == month &&
        other.year == year &&
        other.label == label;
  }

  @override
  int get hashCode => Object.hash(month, year, label);
}

class MonthPeriodHelper {
  static const List<String> indonesianMonthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const MonthPeriodOption allOption = MonthPeriodOption(
    label: 'Semua Bulan',
  );

  static String formatMonthYear(int month, int year) {
    final safeMonth = month.clamp(1, 12);
    return '${indonesianMonthNames[safeMonth - 1]} $year';
  }

  static MonthPeriodOption currentMonthOption({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    return MonthPeriodOption(
      month: now.month,
      year: now.year,
      label: formatMonthYear(now.month, now.year),
    );
  }

  static List<MonthPeriodOption> generateOptions({
    DateTime? referenceDate,
    int monthCount = 12,
    bool includeAll = true,
  }) {
    final now = referenceDate ?? DateTime.now();
    final options = <MonthPeriodOption>[
      if (includeAll) allOption,
    ];

    for (var i = 0; i < monthCount; i++) {
      final date = DateTime(now.year, now.month - i, 1);
      options.add(
        MonthPeriodOption(
          month: date.month,
          year: date.year,
          label: formatMonthYear(date.month, date.year),
        ),
      );
    }

    return options;
  }
}

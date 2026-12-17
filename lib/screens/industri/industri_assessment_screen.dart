import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/scp_page_header.dart';

class IndustriAssessmentScreen extends StatefulWidget {
  final AppState state;
  final IndustryPlacement placement;
  final VoidCallback onBack;
  final VoidCallback onSaved;

  const IndustriAssessmentScreen({
    super.key,
    required this.state,
    required this.placement,
    required this.onBack,
    required this.onSaved,
  });

  @override
  State<IndustriAssessmentScreen> createState() =>
      _IndustriAssessmentScreenState();
}

class _IndustriAssessmentScreenState extends State<IndustriAssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _instructorController;
  late final TextEditingController _notesController;
  late final List<int> _scores;
  late final List<TextEditingController> _scoreControllers;
  late final List<TextEditingController> _descControllers;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.placement.assessment;
    _instructorController = TextEditingController(
      text: existing?.instructorName ?? widget.state.currentUser.name,
    );
    _notesController = TextEditingController(
      text: existing?.industryNotes ?? '',
    );

    _scores = [
      existing?.disciplineScore ?? 85,
      existing?.teamworkScore ?? 85,
      existing?.initiativeScore ?? 85,
      existing?.responsibilityScore ?? 85,
      existing?.technicalScore ?? 85,
    ];

    _scoreControllers = _scores
        .map((s) => TextEditingController(text: '$s'))
        .toList();

    _descControllers = [
      TextEditingController(text: existing?.tp1Description ?? ''),
      TextEditingController(text: existing?.tp2Description ?? ''),
      TextEditingController(text: existing?.tp3Description ?? ''),
      TextEditingController(text: existing?.tp4Description ?? ''),
      TextEditingController(text: existing?.tp5Description ?? ''),
    ];
  }

  @override
  void dispose() {
    _instructorController.dispose();
    _notesController.dispose();
    for (final c in _scoreControllers) {
      c.dispose();
    }
    for (final c in _descControllers) {
      c.dispose();
    }
    super.dispose();
  }

  double get _averageScore {
    final total = _scores.fold<int>(0, (sum, v) => sum + v);
    return total / _scores.length;
  }

  void _updateScore(int index, int value) {
    final clamped = value.clamp(0, 100);
    setState(() {
      _scores[index] = clamped;
      final text = '$clamped';
      if (_scoreControllers[index].text != text) {
        _scoreControllers[index].text = text;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final res = await widget.state.saveIndustryAssessmentOnServer(
      placementId: widget.placement.id,
      instructorName: _instructorController.text.trim(),
      disciplineScore: _scores[0],
      tp1Description: _descControllers[0].text.trim(),
      teamworkScore: _scores[1],
      tp2Description: _descControllers[1].text.trim(),
      initiativeScore: _scores[2],
      tp3Description: _descControllers[2].text.trim(),
      responsibilityScore: _scores[3],
      tp4Description: _descControllers[3].text.trim(),
      technicalScore: _scores[4],
      tp5Description: _descControllers[4].text.trim(),
      industryNotes: _notesController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor:
            res.success ? AppColors.statusApprovedText : AppColors.statusAlpa,
      ),
    );

    if (res.success) {
      widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final avg = _averageScore;
    final predicate = PklAssessmentModel.resolvePredicate(avg);
    final predColor = PklAssessmentModel.resolvePredicateColor(predicate);
    final predBg = PklAssessmentModel.resolvePredicateBgColor(predicate);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScpPageHeader(
            title: 'Penilaian Raport PKL',
            studentName: widget.placement.studentName,
            className: widget.placement.classroomName,
            showCycleBadge: false,
            leading: IconButton(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              tooltip: 'Kembali',
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // Ringkasan Nilai Akhir Realtime
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    borderRadius: AppSpacing.radiusLarge,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nilai Akhir (Rata-rata 5 TP)',
                                style: AppTypography.smallHint,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                avg.toStringAsFixed(2),
                                style: AppTypography.tabularFigure.copyWith(
                                  fontSize: 28,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: predBg,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMedium,
                            ),
                          ),
                          child: Text(
                            predicate,
                            style: AppTypography.labelButton.copyWith(
                              color: predColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Nama Instruktur
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    borderRadius: AppSpacing.radiusLarge,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nama Pembimbing / Instruktur DUDI',
                          style: AppTypography.cardTitle,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _instructorController,
                          decoration: const InputDecoration(
                            hintText: 'Nama instruktur penilai di industri',
                            prefixIcon:
                                Icon(Icons.badge_outlined, size: 19),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Nama pembimbing wajib diisi.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  Text(
                    'Capaian 5 Tujuan Pembelajaran (TP)',
                    style: AppTypography.sectionTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Skor 0 sampai 100. Jika deskripsi dikosongkan, sistem akan membuat deskripsi capaian otomatis sesuai predikat nilai.',
                    style: AppTypography.smallHint,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  ...List.generate(
                    PklAssessmentModel.learningObjectives.length,
                    (index) {
                      final obj = PklAssessmentModel.learningObjectives[index];
                      final score = _scores[index];
                      final tpPred = PklAssessmentModel.resolvePredicate(
                        score.toDouble(),
                      );

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: SoftCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          borderRadius: AppSpacing.radiusLarge,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.lightIndigoBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'TP ${obj['number']}',
                                      style: AppTypography.microBadge.copyWith(
                                        color: AppColors.primaryIndigo,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      obj['title'] ?? '',
                                      style: AppTypography.cardTitle.copyWith(
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 96,
                                    child: TextFormField(
                                      controller: _scoreControllers[index],
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(3),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Skor',
                                        suffixText: '/100',
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 10,
                                        ),
                                      ),
                                      onChanged: (val) {
                                        final parsed = int.tryParse(val);
                                        if (parsed != null) {
                                          setState(() {
                                            _scores[index] =
                                                parsed.clamp(0, 100);
                                          });
                                        }
                                      },
                                      validator: (val) {
                                        final parsed = int.tryParse(val ?? '');
                                        if (parsed == null ||
                                            parsed < 0 ||
                                            parsed > 100) {
                                          return '0-100';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          tpPred,
                                          style: AppTypography.caption.copyWith(
                                            color: PklAssessmentModel
                                                .resolvePredicateColor(tpPred),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Slider(
                                          value: score.toDouble(),
                                          min: 0,
                                          max: 100,
                                          divisions: 100,
                                          activeColor: AppColors.primaryIndigo,
                                          onChanged: (v) =>
                                              _updateScore(index, v.round()),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              TextFormField(
                                controller: _descControllers[index],
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Deskripsi capaian (opsional, kosongkan untuk otomatis)',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Catatan Industri
                  SoftCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    borderRadius: AppSpacing.radiusLarge,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan Pembimbing Industri (Opsional)',
                          style: AppTypography.cardTitle,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Tuliskan evaluasi umum, keunggulan, atau saran pengembangan siswa...',
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              12,
              AppSpacing.lg,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: PrimaryButton(
              label: _isSubmitting
                  ? 'Menyimpan Penilaian...'
                  : 'Simpan Penilaian Raport PKL',
              icon: Icons.check_circle_outline_rounded,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_typography.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/soft_card.dart';
import '../../widgets/headers/header_with_gradient.dart';

class SiswaPklJournalInputScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onBack;
  final VoidCallback onSuccess;
  final DateTime? initialDate;
  final PklJournal? editingJournal;

  const SiswaPklJournalInputScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onSuccess,
    this.initialDate,
    this.editingJournal,
  });

  @override
  State<SiswaPklJournalInputScreen> createState() =>
      _SiswaPklJournalInputScreenState();
}

class _SiswaPklJournalInputScreenState
    extends State<SiswaPklJournalInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _workplaceController = TextEditingController();
  final _activityController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _selectedDate;
  String _selectedStatus = 'Hadir';
  String _selectedWorkMode = 'WFO';
  XFile? _pickedPhoto;
  Uint8List? _photoBytes;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.editingJournal != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final j = widget.editingJournal!;
      _selectedDate = DateTime.tryParse(j.date) ?? DateTime.now();
      _selectedStatus = j.status;
      _selectedWorkMode = j.workMode ?? 'WFO';
      _workplaceController.text = j.workplaceName ?? '';
      _activityController.text = j.activityDescription;
      _notesController.text = j.notes ?? '';
    } else {
      _selectedDate = widget.initialDate ?? DateTime.now();
      _workplaceController.text =
          widget.state.pklStatus.lastWorkplaceName ?? '';
    }
  }

  @override
  void dispose() {
    _workplaceController.dispose();
    _activityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (_isEditMode) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(yesterday)
          ? yesterday
          : (_selectedDate.isAfter(today) ? today : _selectedDate),
      firstDate: yesterday,
      lastDate: today,
      helpText: 'Pilih Tanggal Kegiatan PKL (Batas H+1)',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _capturePhoto() async {
    try {
      final picker = ImagePicker();
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedPhoto = photo;
        _photoBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka kamera: $e'),
          backgroundColor: AppColors.statusAlpa,
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_isEditMode && _selectedStatus == 'Hadir' && _pickedPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti foto kegiatan PKL wajib diambil saat status Hadir.'),
          backgroundColor: AppColors.statusWarning,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final res = _isEditMode
        ? await widget.state.updateStudentPklJournal(
            id: widget.editingJournal!.id,
            status: _selectedStatus,
            workMode: _selectedStatus == 'Hadir' ? _selectedWorkMode : null,
            workplaceName: _workplaceController.text.trim(),
            activityDescription: _activityController.text.trim(),
            notes: _notesController.text.trim(),
            photoFilePath: _pickedPhoto?.path,
            photoBytes: _photoBytes,
            photoFileName: _pickedPhoto?.name,
          )
        : await widget.state.submitStudentPklJournal(
            date: _selectedDate,
            status: _selectedStatus,
            workMode: _selectedStatus == 'Hadir' ? _selectedWorkMode : null,
            workplaceName: _workplaceController.text.trim(),
            activityDescription: _activityController.text.trim(),
            notes: _notesController.text.trim(),
            photoFilePath: _pickedPhoto?.path,
            photoBytes: _photoBytes,
            photoFileName: _pickedPhoto?.name,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Jurnal PKL berhasil diperbarui.'
                : 'Jurnal PKL berhasil disimpan.',
          ),
          backgroundColor: AppColors.statusHadir,
        ),
      );
      widget.onSuccess();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppColors.statusAlpa,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          HeaderWithGradient(
            isDashboard: false,
            userName: _isEditMode ? 'Ubah Jurnal PKL' : 'Isi Jurnal PKL',
            userSubtitle:
                widget.state.pklStatus.eventTitle ?? 'Praktik Kerja Lapangan',
            leading: IconButton(
              onPressed: widget.onBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SoftCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tanggal Kegiatan PKL',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          InkWell(
                            onTap: _isEditMode ? null : _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 18,
                                    color: AppColors.primaryIndigo,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      formattedDate,
                                      style: AppTypography.cardTitle,
                                    ),
                                  ),
                                  if (!_isEditMode)
                                    Text(
                                      'Ubah',
                                      style: AppTypography.smallHint.copyWith(
                                        color: AppColors.primaryIndigo,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Batas pengisian: hari kegiatan hingga H+1 pukul 23:59 WIB.',
                            style: AppTypography.smallHint,
                          ),

                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Status Kehadiran PKL',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: ['Hadir', 'Sakit', 'Izin'].map((status) {
                              final selected = _selectedStatus == status;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _selectedStatus = status),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.primaryIndigo
                                            : AppColors.background,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primaryIndigo
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Text(
                                        status,
                                        style: AppTypography.cardTitle.copyWith(
                                          fontSize: 13,
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          if (_selectedStatus == 'Hadir') ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Mode / Lokasi Kerja',
                              style: AppTypography.cardTitle,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: ['WFO', 'WFA', 'WFC', 'WFH'].map((mode) {
                                final isSelected = _selectedWorkMode == mode;
                                return ChoiceChip(
                                  label: Text(mode),
                                  selected: isSelected,
                                  onSelected: (_) => setState(() {
                                    _selectedWorkMode = mode;
                                  }),
                                  selectedColor: AppColors.primaryIndigo,
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],

                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _workplaceController,
                            decoration: InputDecoration(
                              labelText: 'Nama Instansi / Tempat PKL (DUDI)',
                              hintText: 'Contoh: PT Teknologi Nusantara',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (value) {
                              if (_selectedStatus == 'Hadir' &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Nama tempat PKL wajib diisi saat status Hadir.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _activityController,
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: 'Uraian Kegiatan / Pekerjaan PKL',
                              hintText:
                                  'Tuliskan ringkasan kegiatan PKL hari ini...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Uraian kegiatan PKL wajib diisi.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _notesController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Catatan Tambahan / Kendala (Opsional)',
                              hintText: 'Keterangan tambahan atau kendala...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Bukti Foto Kegiatan PKL (Realtime)',
                            style: AppTypography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (_photoBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _photoBytes!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ] else if (_isEditMode &&
                              widget.state.apiService.resolveMediaUrl(
                                    widget.editingJournal?.photoUrl,
                                  ) !=
                                  null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 180,
                                width: double.infinity,
                                color: AppColors.background,
                                child: Image.network(
                                  widget.state.apiService.resolveMediaUrl(
                                    widget.editingJournal?.photoUrl,
                                  )!,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                    child: Text(
                                      'Foto tersimpan tidak dapat dimuat',
                                      style: AppTypography.smallHint,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: _capturePhoto,
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: Text(
                                _photoBytes != null
                                    ? 'Ambil Ulang Foto Kamera'
                                    : 'Ambil Foto Kegiatan PKL',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: _isSubmitting
                          ? 'Menyimpan...'
                          : (_isEditMode
                              ? 'Simpan Perubahan'
                              : 'Simpan Jurnal PKL'),
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : _submit,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

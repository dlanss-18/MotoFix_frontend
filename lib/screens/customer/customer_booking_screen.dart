import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/customer_portal_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../utils/photo_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/photo_field.dart';
import '../vehicles/vehicle_form_screen.dart';

/// Form permintaan booking servis untuk pelanggan.
///
/// Akun role `user` (self-service) boleh memilih mekanik yang sudah terdaftar,
/// tetapi tidak diwajibkan: jika dibiarkan kosong, backend menyimpan
/// `mechanic_id` NULL dan bengkel yang menugaskan mekanik. Portal admin tetap
/// mewajibkan pemilihan karena `POST /service-orders` mengharuskannya.
class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({
    super.key,
    required this.portal,
    this.initialComplaint,
  });

  final CustomerPortalProvider portal;

  /// Terisi otomatis ketika booking dibuka dari halaman Daftar Harga Servis.
  final String? initialComplaint;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _complaintController = TextEditingController();
  final _dateController = TextEditingController();

  late List<VehicleModel> _vehicles;
  late List<MechanicModel> _mechanics;

  int? _vehicleId;
  int? _mechanicId;
  DateTime _serviceDate = DateTime.now();
  PickedPhoto? _pickedPhoto;

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _vehicles = widget.portal.vehicles;
    _mechanics = widget.portal.mechanics;
    _vehicleId = _vehicles.length == 1 ? _vehicles.first.id : null;
    // Mode self-service tidak memilih otomatis: mekanik opsional.
    _mechanicId = !widget.portal.selfService && _mechanics.length == 1
        ? _mechanics.first.id
        : null;
    _dateController.text = AppFormatters.date(_serviceDate);

    final initialComplaint = widget.initialComplaint?.trim();
    if (initialComplaint != null && initialComplaint.isNotEmpty) {
      _complaintController.text = initialComplaint;
    }
  }

  @override
  void dispose() {
    _complaintController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _addVehicle() async {
    final customer = widget.portal.customer;
    if (customer == null && !widget.portal.selfService) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VehicleFormScreen(
          initialCustomer: widget.portal.selfService ? null : customer,
          selfService: widget.portal.selfService,
        ),
      ),
    );
    if (!mounted || saved != true) return;

    await widget.portal.load(silent: true);
    if (!mounted) return;
    setState(() {
      _vehicles = widget.portal.vehicles;
      _mechanics = widget.portal.mechanics;
      if (_vehicles.length == 1) _vehicleId = _vehicles.first.id;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Pilih tanggal servis',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _serviceDate = picked;
      _dateController.text = AppFormatters.date(picked);
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await pickPhoto(context);
      if (photo == null || !mounted) return;
      setState(() => _pickedPhoto = photo);
    } on PhotoPickException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_vehicleId == null) {
      setState(() => _error = 'Pilih kendaraan yang akan diservis');
      return;
    }
    if (!widget.portal.selfService && _mechanicId == null) {
      setState(() => _error = 'Pilih mekanik yang akan menangani servis');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await widget.portal.createBooking(
        vehicleId: _vehicleId!,
        // Null pada mode self-service: bengkel yang menugaskan mekanik.
        mechanicId: _mechanicId,
        complaint: _complaintController.text,
        serviceDate: _serviceDate,
        photoBytes: _pickedPhoto?.bytes,
        photoName: _pickedPhoto?.name,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error.fieldErrors.isNotEmpty
            ? error.fieldErrors.first
            : error.message;
      });
    } catch (_) {
      // Jangan biarkan tombol berputar selamanya jika terjadi error tak terduga.
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Gagal mengirim permintaan servis. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.portal.customer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Booking Servis')),
      body: SafeArea(
        child: customer == null
            ? const EmptyState(
                icon: Icons.person_off_outlined,
                title: 'Data pelanggan tidak tersedia',
                message: 'Muat ulang portal pelanggan lalu coba lagi.',
              )
            : _buildForm(customer.name),
      ),
    );
  }

  Widget _buildForm(String customerName) {
    if (_vehicles.isEmpty) {
      return EmptyState(
        icon: Icons.two_wheeler_outlined,
        title: 'Belum ada kendaraan',
        message:
            'Tambahkan kendaraan terlebih dahulu sebelum mengajukan servis.',
        actionLabel: 'Tambah kendaraan',
        onAction: _addVehicle,
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: AppColors.blue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.portal.selfService
                          ? 'Booking untuk $customerName. Pilih mekanik yang '
                              'sudah terdaftar, atau biarkan kosong agar '
                              'bengkel yang menentukan.'
                          : 'Booking untuk $customerName. Backend mewajibkan '
                              'penugasan mekanik pada setiap pesanan servis.',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: AppColors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Data servis'),
            const SizedBox(height: 10),
            _DropdownField<int>(
              label: 'Kendaraan',
              value: _vehicleId,
              hint: 'Pilih kendaraan',
              isRequired: true,
              validator: (value) =>
                  value == null ? 'Kendaraan wajib dipilih' : null,
              items: _vehicles
                  .map(
                    (vehicle) => DropdownMenuItem<int>(
                      value: vehicle.id,
                      child: Text(
                        '${vehicle.plateNumber.toUpperCase()} • '
                        '${vehicle.displayName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _vehicleId = value),
            ),
            const SizedBox(height: 16),
            _DropdownField<int>(
              label: widget.portal.selfService
                  ? 'Mekanik (opsional)'
                  : 'Mekanik',
              value: _mechanicId,
              hint: _mechanics.isEmpty
                  ? 'Belum ada akun mekanik terdaftar'
                  : widget.portal.selfService
                      ? 'Biarkan bengkel memilih mekanik'
                      : 'Pilih mekanik',
              isRequired: !widget.portal.selfService,
              enabled: _mechanics.isNotEmpty,
              validator: (value) {
                if (_mechanics.isEmpty || widget.portal.selfService) return null;
                return value == null ? 'Mekanik wajib dipilih' : null;
              },
              items: _mechanics
                  .map(
                    (mechanic) => DropdownMenuItem<int>(
                      value: mechanic.id,
                      child: Text(
                        mechanic.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _mechanicId = value),
            ),
            if (_mechanics.isEmpty && !widget.portal.selfService) ...[
              const SizedBox(height: 8),
              const Text(
                'Belum ada mekanik terdaftar. Pesanan servis tidak dapat '
                'dibuat sampai akun mekanik tersedia.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 16),
            CustomTextField(
              controller: _complaintController,
              label: 'Keluhan kendaraan',
              hint: 'Contoh: mesin berbunyi kasar dan tarikan lemah',
              maxLines: 4,
              minLines: 3,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              validator: AppValidators.complaint,
              isRequired: true,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _dateController,
              label: 'Tanggal servis',
              hint: 'Pilih tanggal',
              prefixIcon: Icons.calendar_today_outlined,
              readOnly: true,
              onTap: _pickDate,
              validator: (value) => value == null || value.isEmpty
                  ? 'Tanggal wajib diisi'
                  : null,
              isRequired: true,
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Foto pendukung (opsional)'),
            const SizedBox(height: 10),
            PhotoField(
              label: 'Foto kendaraan atau keluhan',
              picked: _pickedPhoto,
              onPick: _pickPhoto,
              onRemove: _pickedPhoto == null
                  ? null
                  : () => setState(() => _pickedPhoto = null),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.redSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 26),
            CustomButton(
              label: 'Kirim permintaan servis',
              icon: Icons.send_rounded,
              isLoading: _isSaving,
              onPressed: _mechanics.isEmpty && !widget.portal.selfService
                  ? null
                  : _submit,
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Status awal pesanan: Menunggu',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.validator,
    this.isRequired = false,
    this.enabled = true,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? hint;
  final String? Function(T?)? validator;
  final bool isRequired;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          items: items,
          validator: validator,
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

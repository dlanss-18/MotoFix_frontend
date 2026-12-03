import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../models/service_order_model.dart';
import '../../models/user_model.dart';
import '../../models/vehicle_model.dart';
import '../../config/api_config.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/customer_service.dart';
import '../../services/service_order_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../utils/photo_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/photo_field.dart';

/// Form pembuatan/pengubahan pesanan servis (admin).
class ServiceOrderFormScreen extends StatefulWidget {
  const ServiceOrderFormScreen({super.key, this.orderId});

  final int? orderId;

  bool get isEdit => orderId != null;

  @override
  State<ServiceOrderFormScreen> createState() => _ServiceOrderFormScreenState();
}

class _ServiceOrderFormScreenState extends State<ServiceOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _complaintController = TextEditingController();
  final _costController = TextEditingController(text: '0');
  final _dateController = TextEditingController();

  List<CustomerModel> _customers = const [];
  List<VehicleModel> _vehicles = const [];
  List<MechanicModel> _mechanics = const [];

  int? _customerId;
  int? _vehicleId;
  int? _mechanicId;
  DateTime _serviceDate = DateTime.now();
  String _status = ServiceStatus.waiting;
  PickedPhoto? _pickedPhoto;
  String? _existingPhoto;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dateController.text = AppFormatters.date(_serviceDate);
    _loadInitial();
  }

  @override
  void dispose() {
    _complaintController.dispose();
    _costController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  List<VehicleModel> get _customerVehicles => _customerId == null
      ? const []
      : _vehicles.where((v) => v.customerId == _customerId).toList();

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        context.read<CustomerService>().list(),
        context.read<VehicleService>().list(),
        context.read<AuthService>().mechanics(),
        if (widget.isEdit)
          context.read<ServiceOrderService>().detail(widget.orderId!),
      ]);

      if (!mounted) return;

      final customers = results[0] as List<CustomerModel>;
      final vehicles = results[1] as List<VehicleModel>;
      final mechanics = results[2] as List<MechanicModel>;
      final order = widget.isEdit
          ? results[3] as ServiceOrderModel
          : null;

      setState(() {
        _customers = customers;
        _vehicles = vehicles;
        _mechanics = mechanics;
        _isLoading = false;

        if (order != null) {
          _customerId = order.customerId;
          _vehicleId = order.vehicleId;
          _mechanicId = order.mechanicId;
          _complaintController.text = order.complaint;
          _serviceDate = order.serviceDate;
          _dateController.text = AppFormatters.date(order.serviceDate);
          _status = order.status;
          _costController.text = order.cost % 1 == 0
              ? order.cost.toInt().toString()
              : order.cost.toString();
          _existingPhoto = order.photo;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.message;
      });
    }
  }

  void _onCustomerChanged(int? customerId) {
    setState(() {
      _customerId = customerId;
      final vehicles = _customerVehicles;
      if (vehicles.length == 1) {
        _vehicleId = vehicles.first.id;
      } else if (_vehicleId != null &&
          !vehicles.any((v) => v.id == _vehicleId)) {
        _vehicleId = null;
      }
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

    if (_customerId == null) {
      setState(() => _error = 'Pilih pelanggan terlebih dahulu');
      return;
    }
    if (_vehicleId == null) {
      setState(() => _error = 'Pilih kendaraan pelanggan');
      return;
    }
    if (_mechanicId == null) {
      setState(() => _error = 'Pilih mekanik yang mengerjakan servis');
      return;
    }

    final costText = _costController.text.trim();
    final cost = costText.isEmpty
        ? 0.0
        : double.parse(costText.replaceAll('.', '').replaceAll(',', '.'));

    setState(() => _isSaving = true);

    try {
      final service = context.read<ServiceOrderService>();
      if (widget.isEdit) {
        await service.update(
          widget.orderId!,
          vehicleId: _vehicleId!,
          mechanicId: _mechanicId!,
          complaint: _complaintController.text,
          serviceDate: _serviceDate,
          status: _status,
          cost: cost,
          photoBytes: _pickedPhoto?.bytes,
          photoName: _pickedPhoto?.name,
        );
      } else {
        await service.create(
          vehicleId: _vehicleId!,
          mechanicId: _mechanicId!,
          complaint: _complaintController.text,
          serviceDate: _serviceDate,
          status: _status,
          cost: cost,
          photoBytes: _pickedPhoto?.bytes,
          photoName: _pickedPhoto?.name,
        );
      }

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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit Pesanan Servis' : 'Pesanan Servis Baru'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingWidget(message: 'Menyiapkan data servis…');
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                label: 'Coba lagi',
                onPressed: _loadInitial,
                outlined: true,
                expanded: false,
              ),
            ],
          ),
        ),
      );
    }

    if (_customers.isEmpty) {
      return _BlockedState(
        icon: Icons.people_outline_rounded,
        title: 'Belum ada pelanggan',
        message:
            'Tambahkan pelanggan dan kendaraannya sebelum membuat pesanan servis.',
        onRetry: _loadInitial,
      );
    }

    final vehicles = _customerVehicles;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Data servis'),
            const SizedBox(height: 10),
            _DropdownField<int>(
              key: ValueKey('customer-$_customerId'),
              label: 'Pelanggan',
              value: _customerId,
              hint: 'Pilih pelanggan',
              isRequired: true,
              validator: (value) =>
                  value == null ? 'Pelanggan wajib dipilih' : null,
              items: _customers
                  .map(
                    (customer) => DropdownMenuItem<int>(
                      value: customer.id,
                      child: Text(
                        '${customer.name} • ${customer.phone}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _onCustomerChanged,
            ),
            const SizedBox(height: 16),
            _DropdownField<int>(
              key: ValueKey('vehicle-$_customerId-$_vehicleId'),
              label: 'Kendaraan',
              value: _vehicleId,
              hint: _customerId == null
                  ? 'Pilih pelanggan terlebih dahulu'
                  : vehicles.isEmpty
                      ? 'Pelanggan belum memiliki kendaraan'
                      : 'Pilih kendaraan',
              isRequired: true,
              enabled: _customerId != null && vehicles.isNotEmpty,
              validator: (value) {
                if (_customerId == null) return null;
                if (vehicles.isEmpty) return null;
                return value == null ? 'Kendaraan wajib dipilih' : null;
              },
              items: vehicles
                  .map(
                    (vehicle) => DropdownMenuItem<int>(
                      value: vehicle.id,
                      child: Text(
                        '${vehicle.plateNumber.toUpperCase()} • ${vehicle.displayName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _vehicleId = value),
            ),
            if (_customerId != null && vehicles.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Pelanggan ini belum memiliki kendaraan. Tambahkan kendaraan '
                'lewat menu Kendaraan.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 16),
            _DropdownField<int>(
              key: ValueKey('mechanic-$_mechanicId'),
              label: 'Mekanik',
              value: _mechanicId,
              hint: _mechanics.isEmpty
                  ? 'Belum ada akun mekanik'
                  : 'Pilih mekanik',
              isRequired: true,
              enabled: _mechanics.isNotEmpty,
              validator: (value) {
                if (_mechanics.isEmpty) return null;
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
            if (_mechanics.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Belum ada mekanik terdaftar. Minta mekanik mendaftar melalui '
                'halaman registrasi aplikasi.',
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _dateController,
                    label: 'Tanggal servis',
                    hint: 'Pilih tanggal',
                    prefixIcon: Icons.calendar_today_outlined,
                    readOnly: true,
                    onTap: _pickDate,
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Tanggal wajib diisi' : null,
                    isRequired: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomTextField(
                    controller: _costController,
                    label: 'Biaya servis',
                    hint: '0',
                    prefixIcon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(12),
                    ],
                    validator: AppValidators.cost,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatusDropdown(
              value: _status,
              onChanged: (value) => setState(() => _status = value),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Foto pendukung'),
            const SizedBox(height: 10),
            PhotoField(
              label: 'Foto kendaraan / pekerjaan',
              picked: _pickedPhoto,
              existingUrl: ApiConfig.photoUrl(_existingPhoto),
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
              label: widget.isEdit
                  ? 'Simpan perubahan'
                  : 'Buat pesanan servis',
              icon: Icons.check_rounded,
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _BlockedState extends StatelessWidget {
  const _BlockedState({
    required this.icon,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 62,
              width: 62,
              decoration: const BoxDecoration(
                color: AppColors.orangeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.warning, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              label: 'Muat ulang',
              onPressed: onRetry,
              outlined: true,
              expanded: false,
              height: 44,
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    super.key,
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
          onChanged: enabled ? onChanged : null,
          validator: validator,
        ),
      ],
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text(
              'Status servis',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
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
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            prefixIcon: Icon(Icons.flag_outlined, size: 19),
          ),
          items: ServiceStatus.all
              .map(
                (status) => DropdownMenuItem<String>(
                  value: status,
                  child: Text(ServiceStatus.label(status)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/photo_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/photo_field.dart';
import '../customers/customer_form_screen.dart';

/// Form tambah/ubah kendaraan dengan upload foto (multipart field `photo`).
///
/// [selfService] dipakai akun role `user`: pemilihan pelanggan disembunyikan
/// karena backend otomatis memakai pelanggan milik akun yang login.
class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({
    super.key,
    this.vehicle,
    this.initialCustomer,
    this.selfService = false,
  });

  final VehicleModel? vehicle;
  final CustomerModel? initialCustomer;
  final bool selfService;

  bool get isEdit => vehicle != null;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _plateController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _yearController;

  List<CustomerModel> _customers = const [];
  int? _customerId;
  PickedPhoto? _pickedPhoto;

  bool _isLoadingCustomers = true;
  bool _isSaving = false;
  String? _loadError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _plateController = TextEditingController(text: vehicle?.plateNumber ?? '');
    _brandController = TextEditingController(text: vehicle?.brand ?? '');
    _modelController = TextEditingController(text: vehicle?.model ?? '');
    _yearController = TextEditingController(
      text: vehicle?.year?.toString() ?? '',
    );
    _customerId = vehicle?.customerId ?? widget.initialCustomer?.id;

    if (widget.selfService) {
      _isLoadingCustomers = false;
    } else {
      _loadCustomers();
    }
  }

  @override
  void dispose() {
    _plateController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _isLoadingCustomers = true;
      _loadError = null;
    });

    try {
      final data = await context.read<CustomerService>().list();
      if (!mounted) return;
      setState(() {
        _customers = data;
        _isLoadingCustomers = false;
        if (_customerId == null && data.length == 1) {
          _customerId = data.first.id;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingCustomers = false;
        _loadError = error.message;
      });
    }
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
    if (!widget.selfService && _customerId == null) {
      setState(() => _error = 'Pilih pelanggan terlebih dahulu');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final service = context.read<VehicleService>();
      final year = int.parse(_yearController.text.trim());

      if (widget.isEdit) {
        await service.update(
          widget.vehicle!.id,
          customerId: widget.selfService ? null : _customerId,
          plateNumber: _plateController.text,
          brand: _brandController.text,
          model: _modelController.text,
          year: year,
          photoBytes: _pickedPhoto?.bytes,
          photoName: _pickedPhoto?.name,
        );
      } else {
        await service.create(
          customerId: widget.selfService ? null : _customerId,
          plateNumber: _plateController.text,
          brand: _brandController.text,
          model: _modelController.text,
          year: year,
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
        title: Text(widget.isEdit ? 'Edit Kendaraan' : 'Tambah Kendaraan'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoadingCustomers) {
      return const LoadingWidget(message: 'Memuat data pelanggan…');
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
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                label: 'Coba lagi',
                onPressed: _loadCustomers,
                outlined: true,
                expanded: false,
              ),
            ],
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!widget.selfService && _customers.isEmpty)
              _NoCustomerBanner(onRefresh: _loadCustomers)
            else ...[
              if (!widget.selfService) ...[
                _DropdownField<int>(
                  label: 'Pelanggan',
                  value: _customerId,
                  hint: 'Pilih pelanggan',
                  isRequired: true,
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
                  onChanged: (value) => setState(() => _customerId = value),
                ),
                const SizedBox(height: 16),
              ],
              CustomTextField(
                controller: _plateController,
                label: 'Nomor polisi',
                hint: 'B 1234 XYZ',
                prefixIcon: Icons.pin_outlined,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[A-Za-z0-9\s-]'),
                  ),
                ],
                validator: AppValidators.plateNumber,
                isRequired: true,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _brandController,
                      label: 'Merek',
                      hint: 'Honda',
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: AppValidators.vehicleBrand,
                      isRequired: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _modelController,
                      label: 'Model',
                      hint: 'Beat',
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: AppValidators.vehicleModel,
                      isRequired: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _yearController,
                label: 'Tahun',
                hint: '2021',
                prefixIcon: Icons.event_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: AppValidators.year,
                isRequired: true,
              ),
              const SizedBox(height: 20),
              PhotoField(
                label: 'Foto kendaraan',
                picked: _pickedPhoto,
                existingUrl: widget.vehicle?.photoUrl,
                onPick: _pickPhoto,
                onRemove: () => setState(() => _pickedPhoto = null),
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
                label: widget.isEdit ? 'Simpan perubahan' : 'Tambah kendaraan',
                icon: Icons.save_outlined,
                isLoading: _isSaving,
                onPressed: _submit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoCustomerBanner extends StatelessWidget {
  const _NoCustomerBanner({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.person_off_outlined,
            color: AppColors.warning,
            size: 26,
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada pelanggan',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kendaraan harus dimiliki oleh pelanggan. Tambahkan pelanggan '
            'terlebih dahulu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          CustomButton(
            label: 'Tambah pelanggan',
            icon: Icons.person_add_alt_1_rounded,
            expanded: false,
            height: 44,
            onPressed: () async {
              final saved = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const CustomerFormScreen(),
                ),
              );
              if (saved == true) onRefresh();
            },
          ),
        ],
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
    this.isRequired = false,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? hint;
  final bool isRequired;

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
          onChanged: onChanged,
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';

/// Form tambah/ubah pelanggan.
///
/// [selfService] dipakai akun role `user` untuk mengubah profil sendiri lewat
/// `PUT /api/customers/me`, bukan endpoint admin.
class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({
    super.key,
    this.customer,
    this.selfService = false,
  });

  final CustomerModel? customer;
  final bool selfService;

  bool get isEdit => customer != null;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?.name ?? '');
    _phoneController =
        TextEditingController(text: widget.customer?.phone ?? '');
    _addressController =
        TextEditingController(text: widget.customer?.address ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final service = context.read<CustomerService>();
      if (widget.selfService) {
        await service.updateMe(
          name: _nameController.text,
          phone: _phoneController.text,
          address: _addressController.text,
        );
      } else if (widget.isEdit) {
        await service.update(
          widget.customer!.id,
          name: _nameController.text,
          phone: _phoneController.text,
          address: _addressController.text,
        );
      } else {
        await service.create(
          name: _nameController.text,
          phone: _phoneController.text,
          address: _addressController.text,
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
        title: Text(
          widget.selfService
              ? 'Edit Profil'
              : (widget.isEdit ? 'Edit Pelanggan' : 'Tambah Pelanggan'),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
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
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.selfService
                              ? 'Perbarui nama, nomor telepon, dan alamat Anda. '
                                  'Email akun tidak dapat diubah dari sini.'
                              : (widget.isEdit
                                  ? 'Perubahan data pelanggan langsung tersimpan di database.'
                                  : 'Data pelanggan diperlukan sebelum menambahkan kendaraan.'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.5,
                            color: AppColors.blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                CustomTextField(
                  controller: _nameController,
                  label: 'Nama lengkap',
                  hint: 'Contoh: Andi Wijaya',
                  prefixIcon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => AppValidators.name(
                    value,
                    label: 'Nama pelanggan',
                  ),
                  isRequired: true,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Nomor telepon',
                  hint: '0812xxxxxxx',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: AppValidators.phone,
                  isRequired: true,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _addressController,
                  label: 'Alamat',
                  hint: 'Jl. Merdeka No. 10',
                  prefixIcon: Icons.location_on_outlined,
                  maxLines: 3,
                  minLines: 3,
                  maxLength: 255,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  validator: AppValidators.address,
                  helperText: 'Opsional, maksimal 255 karakter.',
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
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
                    ),
                  ),
                ],
                const SizedBox(height: 26),
                CustomButton(
                  label: widget.isEdit || widget.selfService
                      ? 'Simpan perubahan'
                      : 'Tambah pelanggan',
                  icon: Icons.save_outlined,
                  isLoading: _isSaving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

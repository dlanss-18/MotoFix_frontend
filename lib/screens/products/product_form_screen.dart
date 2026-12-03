import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../models/product_model.dart';
import '../../services/api_service.dart';
import '../../services/catalog_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/photo_helper.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/photo_field.dart';

/// Form tambah/ubah produk untuk admin.
///
/// Foto dipilih dan dipratinjau di Flutter, lalu dikirim bersama data produk
/// sebagai multipart/form-data. Backend yang mengunggah ke Cloudinary dan
/// menyimpan `image_url` + `image_public_id` ke MySQL.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final ProductModel? product;

  bool get isEdit => product != null;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;

  List<ProductCategoryModel> _categories = const [];
  int? _categoryId;
  bool _isAvailable = true;
  PickedPhoto? _pickedPhoto;
  bool _removeImage = false;

  bool _isLoadingCategories = true;
  bool _isSaving = false;
  String? _loadError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final product = widget.product;

    _nameController = TextEditingController(text: product?.name ?? '');
    _brandController = TextEditingController(text: product?.brand ?? '');
    _descriptionController =
        TextEditingController(text: product?.description ?? '');
    _priceController = TextEditingController(
      text: product == null ? '' : _formatNumber(product.price),
    );
    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '0',
    );

    _categoryId = product?.categoryId;
    _isAvailable = product?.isAvailable ?? true;

    _loadCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  String _formatNumber(num value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _loadError = null;
    });

    try {
      final data = await context.read<CatalogService>().productCategories();

      if (!mounted) return;
      setState(() {
        _categories = data;
        if (_categoryId != null &&
            !data.any((category) => category.id == _categoryId)) {
          _categoryId = null;
        }
        _isLoadingCategories = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingCategories = false;
        _loadError = error.message;
      });
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await pickPhoto(
        context,
        maxSizeBytes: ApiConfig.maxProductPhotoSizeBytes,
        allowedExtensions: ApiConfig.allowedProductPhotoExtensions,
      );
      if (photo == null || !mounted) return;

      setState(() {
        _pickedPhoto = photo;
        _removeImage = false;
      });
    } on PhotoPickException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  void _removePhoto() {
    setState(() {
      _pickedPhoto = null;
      if (widget.product?.hasImage == true) {
        _removeImage = true;
      }
    });
  }

  String? _validatePrice(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Harga wajib diisi';
    final price = num.tryParse(text);
    if (price == null) return 'Harga harus berupa angka';
    if (price < 0) return 'Harga tidak boleh negatif';
    return null;
  }

  String? _validateStock(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final stock = int.tryParse(text);
    if (stock == null) return 'Stok harus berupa angka';
    if (stock < 0) return 'Stok tidak boleh negatif';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_categoryId == null) {
      setState(() => _error = 'Pilih kategori produk terlebih dahulu');
      return;
    }

    final price = num.tryParse(_priceController.text.trim()) ?? 0;
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final description = _descriptionController.text.trim();

    setState(() => _isSaving = true);

    try {
      final service = context.read<CatalogService>();

      if (widget.isEdit) {
        await service.updateProduct(
          widget.product!.id,
          categoryId: _categoryId!,
          name: _nameController.text,
          brand: _brandController.text,
          description: description,
          price: price,
          stock: stock,
          isAvailable: _isAvailable,
          removeImage: _removeImage && _pickedPhoto == null,
          photoBytes: _pickedPhoto?.bytes,
          photoName: _pickedPhoto?.name,
        );
      } else {
        await service.createProduct(
          categoryId: _categoryId!,
          name: _nameController.text,
          brand: _brandController.text,
          description: description,
          price: price,
          stock: stock,
          isAvailable: _isAvailable,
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
    final product = widget.product;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: SafeArea(child: _buildBody(product)),
    );
  }

  Widget _buildBody(ProductModel? product) {
    if (_isLoadingCategories) {
      return const LoadingWidget(message: 'Memuat kategori produk…');
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 32,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 10),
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
                onPressed: _loadCategories,
                outlined: true,
                expanded: false,
              ),
            ],
          ),
        ),
      );
    }

    if (_categories.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Kategori produk belum tersedia. Jalankan migration katalog '
            'produk terlebih dahulu.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final existingImageUrl =
        _removeImage ? null : product?.photoUrl;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          PhotoField(
            label: 'Foto produk',
            picked: _pickedPhoto,
            existingUrl: existingImageUrl,
            onPick: _pickPhoto,
            onRemove: (product?.hasImage == true || _pickedPhoto != null)
                ? _removePhoto
                : null,
            helperText: 'JPG, JPEG, PNG, atau WEBP. Maksimal 5 MB.',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.cloud_done_outlined,
                  size: 16,
                  color: AppColors.blue,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Foto diunggah ke Cloudinary saat produk disimpan. '
                    'Foto lama otomatis diganti tanpa menghapus data produk.',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.5,
                      color: AppColors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _CategoryDropdown(
            categories: _categories,
            value: _categoryId,
            onChanged: (value) => setState(() => _categoryId = value),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _nameController,
            label: 'Nama produk',
            hint: 'Shell Advance AX7 1L',
            prefixIcon: Icons.inventory_2_outlined,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Nama produk wajib diisi';
              if (text.length < 2) return 'Nama produk minimal 2 karakter';
              if (text.length > 120) return 'Nama produk maksimal 120 karakter';
              return null;
            },
            isRequired: true,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _brandController,
            label: 'Merek',
            hint: 'Shell',
            prefixIcon: Icons.storefront_outlined,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Merek wajib diisi';
              if (text.length > 80) return 'Merek maksimal 80 karakter';
              return null;
            },
            isRequired: true,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _priceController,
                  label: 'Harga',
                  hint: '65000',
                  prefixIcon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: _validatePrice,
                  isRequired: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomTextField(
                  controller: _stockController,
                  label: 'Stok',
                  hint: '0',
                  prefixIcon: Icons.warehouse_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: _validateStock,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _descriptionController,
            label: 'Deskripsi',
            hint: 'Keterangan singkat produk…',
            maxLines: 4,
            minLines: 3,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.newline,
            validator: (value) {
              if ((value?.trim().length ?? 0) > 500) {
                return 'Deskripsi maksimal 500 karakter';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
            child: SwitchListTile.adaptive(
              value: _isAvailable,
              onChanged: (value) => setState(() => _isAvailable = value),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.blue,
              title: const Text(
                'Tersedia untuk pelanggan',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: const Text(
                'Produk tetap ditandai habis jika stok 0.',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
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
            label: widget.isEdit ? 'Simpan perubahan' : 'Tambah produk',
            icon: widget.isEdit ? Icons.save_outlined : Icons.add_rounded,
            isLoading: _isSaving,
            onPressed: _submit,
          ),
          if (_isSaving) ...[
            const SizedBox(height: 10),
            const Text(
              'Mengunggah foto ke Cloudinary dan menyimpan produk…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  final List<ProductCategoryModel> categories;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text(
              'Kategori',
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
        DropdownButtonFormField<int>(
          initialValue: value,
          isExpanded: true,
          hint: const Text(
            'Pilih kategori',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
          items: categories
              .map(
                (category) => DropdownMenuItem<int>(
                  value: category.id,
                  child: Text(
                    category.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

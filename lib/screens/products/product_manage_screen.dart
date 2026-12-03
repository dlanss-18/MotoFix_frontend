import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../services/api_service.dart';
import '../../services/catalog_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/product_catalog_widgets.dart';
import 'product_form_screen.dart';

/// Daftar produk untuk admin: tambah, edit, ganti foto, dan hapus produk.
///
/// Semua aksi dikirim ke API dengan JWT admin. Foto produk berasal dari
/// Cloudinary dan penghapusan produk juga membersihkan gambar di Cloudinary.
class ProductManageScreen extends StatefulWidget {
  const ProductManageScreen({super.key});

  @override
  State<ProductManageScreen> createState() => _ProductManageScreenState();
}

class _ProductManageScreenState extends State<ProductManageScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<ProductModel> _products = const [];
  bool _isLoading = true;
  String? _error;
  int? _deletingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final data = await context.read<CatalogService>().products();
      if (!mounted) return;
      setState(() {
        _products = data;
        _isLoading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  List<ProductModel> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _products;
    return _products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  Future<void> _openForm([ProductModel? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );

    if (saved != true || !mounted) return;

    showAppSnackBar(
      context,
      product == null
          ? 'Produk berhasil ditambahkan'
          : 'Produk berhasil diperbarui',
    );
    await _load(silent: true);
  }

  Future<void> _delete(ProductModel product) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus produk?',
      message:
          '${product.name} akan dihapus dari katalog. Foto produk di '
          'Cloudinary juga ikut dihapus dan tindakan ini tidak dapat '
          'dibatalkan.',
      confirmLabel: 'Hapus produk',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    setState(() => _deletingId = product.id);

    try {
      await context.read<CatalogService>().deleteProduct(product.id);
      if (!mounted) return;
      setState(() {
        _deletingId = null;
        _products = _products
            .where((item) => item.id != product.id)
            .toList(growable: false);
      });
      showAppSnackBar(context, 'Produk dan fotonya berhasil dihapus');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _deletingId = null);
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Produk'),
        actions: [
          IconButton(
            tooltip: 'Tambah produk',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Produk'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _products.isEmpty) {
      return const LoadingWidget(message: 'Memuat produk…');
    }

    if (_error != null && _products.isEmpty) {
      return ErrorStateWidget(message: _error!, onRetry: _load);
    }

    final products = _filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Cari produk, merek, atau kategori…',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Row(
            children: [
              Text(
                '${products.length} produk',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.cloud_done_outlined,
                size: 13,
                color: AppColors.success,
              ),
              const SizedBox(width: 4),
              const Text(
                'Foto di Cloudinary',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(silent: true),
            color: AppColors.blue,
            child: products.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 360,
                        child: EmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: _searchController.text.trim().isEmpty
                              ? 'Belum ada produk'
                              : 'Produk tidak ditemukan',
                          message: _searchController.text.trim().isEmpty
                              ? 'Tambahkan produk sparepart pertama untuk '
                                  'ditampilkan di katalog pelanggan.'
                              : 'Coba kata kunci lain.',
                          actionLabel: _searchController.text.trim().isEmpty
                              ? 'Tambah produk'
                              : 'Reset pencarian',
                          onAction: _searchController.text.trim().isEmpty
                              ? () => _openForm()
                              : () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _ProductAdminTile(
                        product: product,
                        isDeleting: _deletingId == product.id,
                        onEdit: () => _openForm(product),
                        onDelete: () => _delete(product),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _ProductAdminTile extends StatelessWidget {
  const _ProductAdminTile({
    required this.product,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: isDeleting ? null : onEdit,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 68,
              width: 68,
              child: ProductImage(product: product),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.brand} • ${product.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppFormatters.currency(product.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ProductAvailabilityBadge(
                      available: product.isAvailable,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Stok ${product.stock}',
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit produk',
                visualDensity: VisualDensity.compact,
                onPressed: isDeleting ? null : onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: AppColors.blue,
                ),
              ),
              if (isDeleting)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  tooltip: 'Hapus produk',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.danger,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

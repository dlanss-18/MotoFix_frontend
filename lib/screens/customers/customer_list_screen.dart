import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../widgets/customer_tile.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../customer/customer_portal_screen.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

/// Daftar pelanggan dengan pencarian dan aksi admin.
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key, this.isActive = false});

  final bool isActive;

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<CustomerModel> _customers = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CustomerListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _load(silent: true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _load(silent: true);
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final data = await context
          .read<CustomerService>()
          .list(query: _searchController.text);
      if (!mounted) return;
      setState(() {
        _customers = data;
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

  Future<void> _openForm({CustomerModel? customer}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(customer: customer),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(
        context,
        customer == null
            ? 'Pelanggan berhasil ditambahkan'
            : 'Pelanggan berhasil diperbarui',
      );
      _load(silent: true);
    }
  }

  Future<void> _openDetail(CustomerModel customer) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerDetailScreen(customerId: customer.id),
      ),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _openPortal(CustomerModel customer) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CustomerPortalScreen(customer: customer),
      ),
    );
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pelanggan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => _load(),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.blue,
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Tambah',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Cari nama atau nomor telepon',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _load(silent: true);
                        },
                      ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(silent: true),
              color: AppColors.blue,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    if (_isLoading && _customers.isEmpty) {
      return const LoadingWidget(message: 'Memuat pelanggan…');
    }

    if (_error != null && _customers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 380,
            child: ErrorStateWidget(message: _error!, onRetry: _load),
          ),
        ],
      );
    }

    if (_customers.isEmpty) {
      final hasQuery = _searchController.text.trim().isNotEmpty;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 380,
            child: EmptyState(
              icon: hasQuery
                  ? Icons.search_off_rounded
                  : Icons.people_outline_rounded,
              title: hasQuery
                  ? 'Pelanggan tidak ditemukan'
                  : 'Belum ada pelanggan',
              message: hasQuery
                  ? 'Coba kata kunci lain atau periksa ejaan.'
                  : 'Tambahkan pelanggan pertama untuk mulai membuat '
                      'pesanan servis.',
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
      itemCount: _customers.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              '${_customers.length} pelanggan terdaftar',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          );
        }
        final customer = _customers[index - 1];
        return CustomerTile(
          customer: customer,
          onTap: () => _openDetail(customer),
          trailing: isAdmin
              ? IconButton(
                  tooltip: 'Buka portal pelanggan',
                  onPressed: () => _openPortal(customer),
                  icon: const Icon(
                    Icons.phone_iphone_rounded,
                    size: 19,
                    color: AppColors.blue,
                  ),
                )
              : null,
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/vehicle_tile.dart';
import 'vehicle_detail_screen.dart';
import 'vehicle_form_screen.dart';

/// Daftar kendaraan dengan pencarian dan filter pelanggan.
class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key, this.isActive = false});

  final bool isActive;

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<VehicleModel> _vehicles = const [];
  List<CustomerModel> _customers = const [];
  CustomerModel? _customerFilter;

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant VehicleListScreen oldWidget) {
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
      final results = await Future.wait<dynamic>([
        context.read<VehicleService>().list(
              query: _searchController.text,
              customerId: _customerFilter?.id,
            ),
        if (_customers.isEmpty) context.read<CustomerService>().list(),
      ]);

      if (!mounted) return;
      setState(() {
        _vehicles = results[0] as List<VehicleModel>;
        if (results.length > 1) {
          _customers = results[1] as List<CustomerModel>;
        }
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

  Future<void> _showFilter() async {
    if (_customers.isEmpty) {
      showAppSnackBar(
        context,
        'Belum ada pelanggan untuk dijadikan filter.',
        isError: true,
      );
      return;
    }

    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 36,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: Row(
                  children: [
                    Text(
                      'Filter pelanggan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.people_alt_outlined, size: 20),
                      title: const Text(
                        'Semua pelanggan',
                        style: TextStyle(fontSize: 13),
                      ),
                      trailing: _customerFilter == null
                          ? const Icon(
                              Icons.check_circle_rounded,
                              size: 19,
                              color: AppColors.blue,
                            )
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(0),
                    ),
                    const Divider(height: 1),
                    ..._customers.map(
                      (customer) => ListTile(
                        leading: CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.slateSoft,
                          child: Text(
                            customer.initials,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        title: Text(
                          customer.name,
                          style: const TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          customer.phone,
                          style: const TextStyle(fontSize: 10.5),
                        ),
                        trailing: _customerFilter?.id == customer.id
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 19,
                                color: AppColors.blue,
                              )
                            : null,
                        onTap: () =>
                            Navigator.of(sheetContext).pop(customer.id),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;
    setState(() {
      _customerFilter = selected == 0
          ? null
          : _customers.firstWhere((customer) => customer.id == selected);
    });
    _load(silent: true);
  }

  Future<void> _openForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const VehicleFormScreen()),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Kendaraan berhasil ditambahkan');
      _load(silent: true);
    }
  }

  Future<void> _openDetail(VehicleModel vehicle) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VehicleDetailScreen(vehicleId: vehicle.id),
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
        title: const Text('Kendaraan'),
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
              onPressed: _openForm,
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
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Cari plat, merek, atau model',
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
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: _customerFilter == null
                        ? AppColors.card
                        : AppColors.blue,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _customerFilter == null
                          ? AppColors.border
                          : AppColors.blue,
                    ),
                  ),
                  child: IconButton(
                    tooltip: 'Filter pelanggan',
                    onPressed: _showFilter,
                    icon: Icon(
                      Icons.filter_list_rounded,
                      size: 21,
                      color: _customerFilter == null
                          ? AppColors.textSecondary
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_customerFilter != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _customerFilter!.name,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.blue,
                          ),
                        ),
                        const SizedBox(width: 3),
                        InkWell(
                          onTap: () {
                            setState(() => _customerFilter = null);
                            _load(silent: true);
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: AppColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
    if (_isLoading && _vehicles.isEmpty) {
      return const LoadingWidget(message: 'Memuat kendaraan…');
    }

    if (_error != null && _vehicles.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 360,
            child: ErrorStateWidget(message: _error!, onRetry: _load),
          ),
        ],
      );
    }

    if (_vehicles.isEmpty) {
      final hasFilter =
          _searchController.text.trim().isNotEmpty || _customerFilter != null;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 380,
            child: EmptyState(
              icon: Icons.two_wheeler_outlined,
              title: hasFilter
                  ? 'Kendaraan tidak ditemukan'
                  : 'Belum ada kendaraan',
              message: hasFilter
                  ? 'Ubah kata kunci atau filter pelanggan.'
                  : 'Tambahkan kendaraan pelanggan untuk mulai mencatat servis.',
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
      itemCount: _vehicles.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            '${_vehicles.length} kendaraan terdaftar',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          );
        }
        final vehicle = _vehicles[index - 1];
        return VehicleTile(
          vehicle: vehicle,
          onTap: () => _openDetail(vehicle),
        );
      },
    );
  }
}

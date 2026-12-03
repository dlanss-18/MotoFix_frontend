import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/vehicle_tile.dart';
import '../customer/customer_portal_screen.dart';
import '../vehicles/vehicle_detail_screen.dart';
import '../vehicles/vehicle_form_screen.dart';
import 'customer_form_screen.dart';

/// Detail pelanggan beserta daftar kendaraannya.
class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({super.key, required this.customerId});

  final int customerId;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  CustomerModel? _customer;
  bool _isLoading = true;
  String? _error;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final customer =
          await context.read<CustomerService>().detail(widget.customerId);
      if (!mounted) return;
      setState(() {
        _customer = customer;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _edit() async {
    final customer = _customer;
    if (customer == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(customer: customer),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Pelanggan berhasil diperbarui');
      _load();
    }
  }

  Future<void> _addVehicle() async {
    final customer = _customer;
    if (customer == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VehicleFormScreen(initialCustomer: customer),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Kendaraan berhasil ditambahkan');
      _load();
    }
  }

  Future<void> _openPortal() async {
    final customer = _customer;
    if (customer == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CustomerPortalScreen(customer: customer),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _delete() async {
    final customer = _customer;
    if (customer == null) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus pelanggan?',
      message:
          'Pelanggan "${customer.name}", seluruh kendaraannya, dan riwayat '
          'servisnya akan dihapus permanen.',
      confirmLabel: 'Ya, hapus',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await context.read<CustomerService>().delete(customer.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final customer = _customer;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Pelanggan'),
        actions: [
          if (isAdmin && customer != null)
            IconButton(
              tooltip: 'Buka portal pelanggan',
              onPressed: _openPortal,
              icon: const Icon(Icons.phone_iphone_rounded, size: 20),
            ),
          if (isAdmin && customer != null)
            IconButton(
              tooltip: 'Edit pelanggan',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          if (isAdmin && customer != null)
            IconButton(
              tooltip: 'Hapus pelanggan',
              onPressed: _isDeleting ? null : _delete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
      body: _buildBody(isAdmin),
    );
  }

  Widget _buildBody(bool isAdmin) {
    if (_isLoading) {
      return const LoadingWidget(message: 'Memuat detail pelanggan…');
    }

    if (_error != null && _customer == null) {
      return ErrorStateWidget(message: _error!, onRetry: _load);
    }

    final customer = _customer!;
    final vehicles = customer.vehicles;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.blue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Container(
                  height: 68,
                  width: 68,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    customer.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  customer.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pelanggan sejak ${AppFormatters.date(customer.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                _ContactRow(
                  icon: Icons.phone_outlined,
                  label: 'Telepon',
                  value: AppFormatters.orDash(customer.phone),
                ),
                const SizedBox(height: 12),
                _ContactRow(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: AppFormatters.orDash(customer.address),
                ),
              ],
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 14),
            AppCard(
              onTap: _openPortal,
              child: Row(
                children: [
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.phone_iphone_rounded,
                      size: 20,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Buka Portal Pelanggan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tampilan layanan dari sisi pelanggan',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Kendaraan (${vehicles.length})',
            actionLabel: isAdmin ? 'Tambah' : null,
            onAction: isAdmin ? _addVehicle : null,
          ),
          const SizedBox(height: 10),
          if (vehicles.isEmpty)
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: EmptyState(
                icon: Icons.two_wheeler_outlined,
                title: 'Belum ada kendaraan',
                message: isAdmin
                    ? 'Tambahkan kendaraan milik pelanggan ini.'
                    : 'Pelanggan ini belum memiliki kendaraan terdaftar.',
                actionLabel: isAdmin ? 'Tambah kendaraan' : null,
                onAction: isAdmin ? _addVehicle : null,
              ),
            )
          else
            ...vehicles.map(
              (vehicle) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: VehicleTile(
                  vehicle: vehicle,
                  showCustomer: false,
                  onTap: () async {
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) =>
                            VehicleDetailScreen(vehicleId: vehicle.id),
                      ),
                    );
                    if (mounted) _load();
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: AppColors.slateSoft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

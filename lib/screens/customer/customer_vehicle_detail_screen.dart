import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_row.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/service_order_tile.dart';
import '../service_orders/service_order_detail_screen.dart';
import '../vehicles/vehicle_form_screen.dart';

/// Detail kendaraan pada portal pelanggan, termasuk riwayat servisnya.
///
/// Pada mode self-service (role `user`), pelanggan boleh mengubah datanya
/// sendiri tetapi tidak menghapus kendaraan (riwayat servis ikut terhapus).
class CustomerVehicleDetailScreen extends StatefulWidget {
  const CustomerVehicleDetailScreen({
    super.key,
    required this.vehicleId,
    this.selfService = false,
  });

  final int vehicleId;
  final bool selfService;

  @override
  State<CustomerVehicleDetailScreen> createState() =>
      _CustomerVehicleDetailScreenState();
}

class _CustomerVehicleDetailScreenState
    extends State<CustomerVehicleDetailScreen> {
  VehicleModel? _vehicle;
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _error;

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
      final vehicle =
          await context.read<VehicleService>().detail(widget.vehicleId);
      if (!mounted) return;
      setState(() {
        _vehicle = vehicle;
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
    final vehicle = _vehicle;
    if (vehicle == null) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VehicleFormScreen(
          vehicle: vehicle,
          selfService: widget.selfService,
        ),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Kendaraan berhasil diperbarui');
      _load();
    }
  }

  Future<void> _delete() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus kendaraan?',
      message:
          'Kendaraan ${vehicle.plateNumber.toUpperCase()} beserta seluruh '
          'riwayat servisnya akan dihapus permanen.',
      confirmLabel: 'Ya, hapus',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await context.read<VehicleService>().delete(vehicle.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  Future<void> _openOrder(int orderId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderDetailScreen(
          orderId: orderId,
          readOnly: true,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicle;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Kendaraan'),
        actions: [
          if (vehicle != null)
            IconButton(
              tooltip: 'Edit kendaraan',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          if (vehicle != null && !widget.selfService)
            IconButton(
              tooltip: 'Hapus kendaraan',
              onPressed: _isDeleting ? null : _delete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingWidget(message: 'Memuat detail kendaraan…');
    }

    if (_error != null && _vehicle == null) {
      return ErrorStateWidget(message: _error!, onRetry: _load);
    }

    final vehicle = _vehicle!;
    final history = vehicle.serviceOrders;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.blue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: vehicle.photoUrl == null
                  ? Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.navy, Color(0xFF263B63)],
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.two_wheeler_rounded,
                            size: 58,
                            color: Colors.white24,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada foto kendaraan',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFB6C2D9),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Image.network(
                      vehicle.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.slateSoft,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          size: 34,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        vehicle.plateNumber.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 20,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.slateSoft,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        vehicle.yearLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  vehicle.displayName,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                InfoRow(
                  label: 'Nomor polisi',
                  value: vehicle.plateNumber.toUpperCase(),
                  icon: Icons.pin_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Merek',
                  value: vehicle.brand,
                  icon: Icons.branding_watermark_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Model',
                  value: vehicle.model,
                  icon: Icons.two_wheeler_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Tahun',
                  value: vehicle.yearLabel,
                  icon: Icons.event_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Terdaftar',
                  value: AppFormatters.date(vehicle.createdAt),
                  icon: Icons.calendar_today_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Riwayat servis (${history.length})'),
          const SizedBox(height: 10),
          if (history.isEmpty)
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: const EmptyState(
                icon: Icons.history_rounded,
                title: 'Belum ada riwayat servis',
                message: 'Riwayat perawatan kendaraan ini akan tampil di sini.',
              ),
            )
          else
            ...history.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ServiceOrderTile(
                  order: order,
                  onTap: () => _openOrder(order.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

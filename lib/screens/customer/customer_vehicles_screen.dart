import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/customer_portal_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/vehicle_tile.dart';
import '../vehicles/vehicle_form_screen.dart';
import 'customer_vehicle_detail_screen.dart';

/// Daftar kendaraan milik pelanggan pada portal pelanggan.
class CustomerVehiclesScreen extends StatelessWidget {
  const CustomerVehiclesScreen({super.key});

  Future<void> _addVehicle(BuildContext context) async {
    final portal = context.read<CustomerPortalProvider>();
    final customer = portal.customer;
    if (customer == null && !portal.selfService) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VehicleFormScreen(
          initialCustomer: portal.selfService ? null : customer,
          selfService: portal.selfService,
        ),
      ),
    );
    if (!context.mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Kendaraan berhasil ditambahkan');
      await portal.load(silent: true);
    }
  }

  Future<void> _openDetail(BuildContext context, int vehicleId) async {
    final portal = context.read<CustomerPortalProvider>();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerVehicleDetailScreen(
          vehicleId: vehicleId,
          selfService: portal.selfService,
        ),
      ),
    );
    if (context.mounted) await portal.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<CustomerPortalProvider>();
    final vehicles = portal.vehicles;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kendaraan Saya'),
        actions: [
          IconButton(
            tooltip: 'Tambah kendaraan',
            onPressed: () => _addVehicle(context),
            icon: const Icon(Icons.add_rounded, size: 22),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => portal.load(silent: true),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addVehicle(context),
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Tambah',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => portal.load(silent: true),
        color: AppColors.blue,
        child: _buildBody(context, vehicles.length),
      ),
    );
  }

  Widget _buildBody(BuildContext context, int count) {
    final portal = context.watch<CustomerPortalProvider>();

    if (portal.isLoading && count == 0) {
      return const LoadingWidget(message: 'Memuat kendaraan…');
    }

    if (portal.error != null && count == 0) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 380,
            child: ErrorStateWidget(
              message: portal.error!,
              onRetry: portal.load,
            ),
          ),
        ],
      );
    }

    if (portal.vehicles.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 420,
            child: EmptyState(
              icon: Icons.two_wheeler_outlined,
              title: 'Belum ada kendaraan',
              message:
                  'Daftarkan kendaraan Anda agar bengkel dapat mencatat '
                  'riwayat servisnya.',
              actionLabel: 'Tambah kendaraan',
              onAction: () => _addVehicle(context),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      itemCount: portal.vehicles.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            '${portal.vehicles.length} kendaraan terdaftar',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          );
        }

        final vehicle = portal.vehicles[index - 1];
        return VehicleTile(
          vehicle: vehicle,
          showCustomer: false,
          onTap: () => _openDetail(context, vehicle.id),
        );
      },
    );
  }
}

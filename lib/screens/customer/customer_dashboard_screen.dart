import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/service_order_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/customer_portal_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/service_order_tile.dart';
import '../../widgets/stat_card.dart';
import '../service_orders/service_order_detail_screen.dart';
import 'customer_booking_screen.dart';
import 'product_catalog_screen.dart';
import 'service_price_screen.dart';

/// Beranda portal pelanggan: kendaraan, ringkasan servis, dan status terbaru.
class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({
    super.key,
    required this.onOpenTab,
    required this.customerFallback,
  });

  final ValueChanged<int> onOpenTab;
  final CustomerModel customerFallback;

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  Future<void> _refresh() =>
      context.read<CustomerPortalProvider>().load(silent: true);

  Future<void> _openBooking() async {
    final portal = context.read<CustomerPortalProvider>();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerBookingScreen(portal: portal),
      ),
    );
    if (!mounted) return;
    if (created == true) {
      showAppSnackBar(context, 'Permintaan servis berhasil dikirim');
    }
  }

  Future<void> _openServicePrices() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ServicePriceScreen(
          portal: context.read<CustomerPortalProvider>(),
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _openProductCatalog() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const ProductCatalogScreen()),
    );
  }

  Future<void> _openOrder(ServiceOrderModel order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderDetailScreen(
          orderId: order.id,
          readOnly: true,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<CustomerPortalProvider>();
    final customer = portal.customer ?? widget.customerFallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.blue,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _CustomerHeader(customer: customer),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (portal.error != null) ...[
                    _RefreshErrorBanner(message: portal.error!),
                    const SizedBox(height: 12),
                  ],
                  SectionHeader(
                    title: 'Kendaraan saya',
                    actionLabel: 'Kelola',
                    onAction: () => widget.onOpenTab(1),
                  ),
                  const SizedBox(height: 10),
                  if (portal.isLoading && portal.vehicles.isEmpty)
                    const SizedBox(height: 150, child: LoadingWidget())
                  else if (portal.vehicles.isEmpty)
                    AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: EmptyState(
                        icon: Icons.two_wheeler_outlined,
                        title: 'Belum ada kendaraan',
                        message:
                            'Tambahkan kendaraan agar Anda dapat mengajukan servis.',
                        actionLabel: 'Tambah kendaraan',
                        onAction: () => widget.onOpenTab(1),
                      ),
                    )
                  else
                    _VehicleSummaryCard(
                      vehicle: portal.primaryVehicle!,
                      vehicleCount: portal.vehicles.length,
                      onTap: () => widget.onOpenTab(1),
                    ),
                  const SizedBox(height: 14),
                  CustomButton(
                    label: 'Booking Servis',
                    icon: Icons.add_circle_outline_rounded,
                    onPressed: _openBooking,
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Layanan & produk'),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _PortalMenuCard(
                            title: 'Daftar Harga Servis',
                            subtitle: 'Lihat harga layanan bengkel',
                            icon: Icons.receipt_long_outlined,
                            color: AppColors.blue,
                            onTap: _openServicePrices,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PortalMenuCard(
                            title: 'Produk Sparepart',
                            subtitle: 'Katalog oli, busi, ban, dan lainnya',
                            icon: Icons.inventory_2_outlined,
                            color: AppColors.orange,
                            onTap: _openProductCatalog,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Kendaraan',
                          value: '${portal.vehicles.length}',
                          icon: Icons.two_wheeler_rounded,
                          color: AppColors.navy,
                          isLoading: portal.isLoading,
                          onTap: () => widget.onOpenTab(1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Servis aktif',
                          value: '${portal.activeOrders.length}',
                          icon: Icons.build_circle_outlined,
                          color: AppColors.orange,
                          caption: 'Menunggu & dikerjakan',
                          isLoading: portal.isLoading,
                          onTap: () => widget.onOpenTab(2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Servis selesai',
                          value: '${portal.doneOrders.length}',
                          icon: Icons.verified_outlined,
                          color: AppColors.success,
                          caption: '${portal.orders.length} total servis',
                          isLoading: portal.isLoading,
                          onTap: () => widget.onOpenTab(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'Total biaya',
                          value: AppFormatters.currency(portal.totalCompletedCost),
                          icon: Icons.payments_outlined,
                          color: AppColors.blue,
                          caption: 'Servis selesai',
                          isLoading: portal.isLoading,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Status servis terbaru',
                    actionLabel: 'Lihat semua',
                    onAction: () => widget.onOpenTab(2),
                  ),
                  const SizedBox(height: 10),
                  if (portal.isLoading && portal.orders.isEmpty)
                    const SizedBox(height: 150, child: LoadingWidget())
                  else if (portal.latestOrders.isEmpty)
                    AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: EmptyState(
                        icon: Icons.build_outlined,
                        title: 'Belum ada riwayat servis',
                        message:
                            'Ajukan booking servis dan pantau statusnya di sini.',
                        actionLabel: 'Booking servis',
                        onAction: _openBooking,
                      ),
                    )
                  else
                    ...portal.latestOrders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ServiceOrderTile(
                          order: order,
                          compact: true,
                          onTap: () => _openOrder(order),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerHeader extends StatelessWidget {
  const _CustomerHeader({required this.customer});

  final CustomerModel customer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, Color(0xFF1E2E4F)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -30,
            child: Container(
              height: 150,
              width: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.blue.withValues(alpha: 0.18),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -50,
            child: Container(
              height: 110,
              width: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.orange.withValues(alpha: 0.12),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 40),
                      const SizedBox(width: 10),
                      const Text(
                        'MotoFix',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: const Text(
                          'Portal Pelanggan',
                          style: TextStyle(
                            color: Color(0xFFBFDBFE),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    '${AppFormatters.greeting()},',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFFB6C2D9),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Pelanggan',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFCD34D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 12,
                        color: Color(0xFFB6C2D9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        customer.phone,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFB6C2D9),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Color(0xFFB6C2D9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        AppFormatters.date(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFB6C2D9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleSummaryCard extends StatelessWidget {
  const _VehicleSummaryCard({
    required this.vehicle,
    required this.vehicleCount,
    required this.onTap,
  });

  final VehicleModel vehicle;
  final int vehicleCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 70,
              width: 70,
              child: vehicle.photoUrl == null
                  ? Container(
                      color: AppColors.slateSoft,
                      child: const Icon(
                        Icons.two_wheeler_rounded,
                        color: AppColors.textSecondary,
                        size: 30,
                      ),
                    )
                  : Image.network(
                      vehicle.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.slateSoft,
                        child: const Icon(
                          Icons.two_wheeler_rounded,
                          color: AppColors.textSecondary,
                          size: 30,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.plateNumber.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vehicle.displayName} • ${vehicle.yearLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (vehicleCount > 1) ...[
                  const SizedBox(height: 5),
                  Text(
                    '+${vehicleCount - 1} kendaraan lainnya',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.blue,
                    ),
                  ),
                ],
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
    );
  }
}

/// Menu pintasan katalog pada dashboard pelanggan.
class _PortalMenuCard extends StatelessWidget {
  const _PortalMenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RefreshErrorBanner extends StatelessWidget {
  const _RefreshErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11,
                height: 1.45,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

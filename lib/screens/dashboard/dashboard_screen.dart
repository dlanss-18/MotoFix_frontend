import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../models/service_order_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/customer_service.dart';
import '../../services/service_order_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/service_order_tile.dart';
import '../../widgets/stat_card.dart';
import '../customers/customer_form_screen.dart';
import '../products/product_manage_screen.dart';
import '../service_orders/service_order_detail_screen.dart';
import '../service_orders/service_order_form_screen.dart';
import '../vehicles/vehicle_form_screen.dart';

/// Dashboard utama.
///
/// Backend belum menyediakan endpoint statistik, sehingga ringkasan
/// dihitung dari data asli endpoint pelanggan, kendaraan, dan servis.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.isActive,
    required this.onOpenTab,
  });

  final bool isActive;
  final ValueChanged<int> onOpenTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<CustomerModel> _customers = const [];
  List<VehicleModel> _vehicles = const [];
  List<ServiceOrderModel> _orders = const [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _load(silent: true);
    }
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
        context.read<CustomerService>().list(),
        context.read<VehicleService>().list(),
        context.read<ServiceOrderService>().list(),
      ]);

      if (!mounted) return;
      setState(() {
        _customers = results[0] as List<CustomerModel>;
        _vehicles = results[1] as List<VehicleModel>;
        _orders = results[2] as List<ServiceOrderModel>;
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

  Future<void> _open(Widget screen) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (changed == true) _load(silent: true);
  }

  Future<void> _openOrder(ServiceOrderModel order) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderDetailScreen(orderId: order.id),
      ),
    );
    if (changed == true) _load(silent: true);
  }

  List<ServiceOrderModel> get _latestOrders => _orders.take(5).toList();

  int get _activeCount => _orders.where((o) => !o.isDone).length;
  int get _doneCount => _orders.where((o) => o.isDone).length;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final name = user?.name ?? 'Pengguna';
    final isAdmin = auth.isAdmin;
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () => _load(silent: true),
        color: AppColors.blue,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _DashboardHeader(
              name: name,
              roleLabel: user?.roleLabel ?? 'Pengguna',
              initials: user?.initials ?? '?',
              isAdmin: isAdmin,
              dateLabel: AppFormatters.longDate(today),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error != null && _orders.isEmpty)
                    SizedBox(
                      height: 260,
                      child: ErrorStateWidget(
                        message: _error!,
                        onRetry: _load,
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Pelanggan',
                            value: '${_customers.length}',
                            icon: Icons.people_alt_outlined,
                            color: AppColors.blue,
                            isLoading: _isLoading,
                            onTap: () => widget.onOpenTab(1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatCard(
                            label: 'Kendaraan',
                            value: '${_vehicles.length}',
                            icon: Icons.two_wheeler_rounded,
                            color: AppColors.navy,
                            isLoading: _isLoading,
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
                            label: 'Sedang berlangsung',
                            value: '$_activeCount',
                            icon: Icons.build_circle_outlined,
                            color: AppColors.orange,
                            caption: 'Menunggu & dikerjakan',
                            isLoading: _isLoading,
                            onTap: () => widget.onOpenTab(3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatCard(
                            label: 'Servis selesai',
                            value: '$_doneCount',
                            icon: Icons.verified_outlined,
                            color: AppColors.success,
                            caption: '${_orders.length} total servis',
                            isLoading: _isLoading,
                            onTap: () => widget.onOpenTab(3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _CompletionCard(
                      done: _doneCount,
                      total: _orders.length,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 22),
                    if (isAdmin) ...[
                      const SectionHeader(title: 'Aksi cepat'),
                      const SizedBox(height: 10),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _QuickAction(
                                icon: Icons.person_add_alt_1_rounded,
                                label: 'Pelanggan',
                                color: AppColors.blue,
                                onTap: () => _open(const CustomerFormScreen()),
                              ),
                            ),
                            Expanded(
                              child: _QuickAction(
                                icon: Icons.add_road_rounded,
                                label: 'Kendaraan',
                                color: AppColors.navy,
                                onTap: () => _open(const VehicleFormScreen()),
                              ),
                            ),
                            Expanded(
                              child: _QuickAction(
                                icon: Icons.handyman_rounded,
                                label: 'Servis',
                                color: AppColors.orange,
                                onTap: () =>
                                    _open(const ServiceOrderFormScreen()),
                              ),
                            ),
                            Expanded(
                              child: _QuickAction(
                                icon: Icons.inventory_2_outlined,
                                label: 'Produk',
                                color: AppColors.success,
                                onTap: () =>
                                    _open(const ProductManageScreen()),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                    ] else ...[
                      AppCard(
                        onTap: () => widget.onOpenTab(3),
                        child: Row(
                          children: [
                            Container(
                              height: 40,
                              width: 40,
                              decoration: BoxDecoration(
                                color: AppColors.orangeSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.assignment_ind_outlined,
                                color: AppColors.warning,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tugas saya',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Hanya pesanan yang ditugaskan kepada Anda',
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
                      const SizedBox(height: 22),
                    ],
                    SectionHeader(
                      title: 'Servis terbaru',
                      actionLabel: 'Lihat semua',
                      onAction: () => widget.onOpenTab(3),
                    ),
                    const SizedBox(height: 10),
                    if (_isLoading && _orders.isEmpty)
                      const SizedBox(height: 160, child: LoadingWidget())
                    else if (_latestOrders.isEmpty)
                      const SizedBox(
                        height: 190,
                        child: EmptyState(
                          icon: Icons.build_outlined,
                          title: 'Belum ada pesanan servis',
                          message:
                              'Pesanan servis terbaru akan tampil di sini.',
                        ),
                      )
                    else
                      ..._latestOrders.map(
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.name,
    required this.roleLabel,
    required this.initials,
    required this.isAdmin,
    required this.dateLabel,
  });

  final String name;
  final String roleLabel;
  final String initials;
  final bool isAdmin;
  final String dateLabel;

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
                        alignment: Alignment.center,
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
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
                          name,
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
                          color: isAdmin
                              ? AppColors.orange.withValues(alpha: 0.2)
                              : AppColors.blue.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          roleLabel,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: isAdmin
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFFBFDBFE),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Color(0xFFB6C2D9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateLabel,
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

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({
    required this.done,
    required this.total,
    required this.isLoading,
  });

  final int done;
  final int total;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : done / total;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Penyelesaian servis',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                isLoading ? '…' : '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: isLoading ? 0 : progress,
              minHeight: 8,
              backgroundColor: AppColors.slateSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            total == 0
                ? 'Belum ada servis tercatat'
                : '$done dari $total pesanan servis selesai',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

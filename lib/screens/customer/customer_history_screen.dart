import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service_order_model.dart';
import '../../providers/customer_portal_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/service_order_tile.dart';
import '../service_orders/service_order_detail_screen.dart';

/// Riwayat servis pelanggan dengan filter status.
class CustomerHistoryScreen extends StatefulWidget {
  const CustomerHistoryScreen({super.key});

  @override
  State<CustomerHistoryScreen> createState() => _CustomerHistoryScreenState();
}

class _CustomerHistoryScreenState extends State<CustomerHistoryScreen> {
  String? _statusFilter;

  List<ServiceOrderModel> _filtered(List<ServiceOrderModel> orders) {
    if (_statusFilter == null) return orders;
    return orders
        .where((order) => order.status == _statusFilter)
        .toList(growable: false);
  }

  Future<void> _openDetail(int orderId) async {
    final portal = context.read<CustomerPortalProvider>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderDetailScreen(
          orderId: orderId,
          readOnly: true,
        ),
      ),
    );
    if (mounted) await portal.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<CustomerPortalProvider>();
    final orders = _filtered(portal.orders);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Servis'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => portal.load(silent: true),
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _StatusFilterChip(
                  label: 'Semua',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                _StatusFilterChip(
                  label: 'Menunggu',
                  color: AppColors.orange,
                  selected: _statusFilter == ServiceStatus.waiting,
                  onTap: () =>
                      setState(() => _statusFilter = ServiceStatus.waiting),
                ),
                _StatusFilterChip(
                  label: 'Dikerjakan',
                  color: AppColors.blue,
                  selected: _statusFilter == ServiceStatus.inProgress,
                  onTap: () =>
                      setState(() => _statusFilter = ServiceStatus.inProgress),
                ),
                _StatusFilterChip(
                  label: 'Selesai',
                  color: AppColors.success,
                  selected: _statusFilter == ServiceStatus.done,
                  onTap: () =>
                      setState(() => _statusFilter = ServiceStatus.done),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => portal.load(silent: true),
              color: AppColors.blue,
              child: _buildBody(portal, orders),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    CustomerPortalProvider portal,
    List<ServiceOrderModel> orders,
  ) {
    if (portal.isLoading && portal.orders.isEmpty) {
      return const LoadingWidget(message: 'Memuat riwayat servis…');
    }

    if (portal.error != null && portal.orders.isEmpty) {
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

    if (orders.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 400,
            child: EmptyState(
              icon: Icons.receipt_long_outlined,
              title: _statusFilter == null
                  ? 'Belum ada riwayat servis'
                  : 'Tidak ada servis '
                      '${ServiceStatus.label(_statusFilter!).toLowerCase()}',
              message: _statusFilter == null
                  ? 'Riwayat servis kendaraan Anda akan tampil di sini.'
                  : 'Coba pilih status lain untuk melihat riwayat.',
            ),
          ),
        ],
      );
    }

    final totalCost = orders
        .where((order) => order.isDone)
        .fold<num>(0, (total, order) => total + order.cost);

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      itemCount: orders.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${orders.length} pesanan servis',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              if (totalCost > 0) ...[
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 34,
                        width: 34,
                        decoration: BoxDecoration(
                          color: AppColors.greenSoft,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.payments_outlined,
                          size: 17,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Total biaya servis selesai',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppFormatters.currency(totalCost),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 4),
            ],
          );
        }

        final order = orders[index - 1];
        return ServiceOrderTile(
          order: order,
          onTap: () => _openDetail(order.id),
        );
      },
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = AppColors.blue,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? color : AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

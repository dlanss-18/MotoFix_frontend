import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service_order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/service_order_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/service_order_tile.dart';
import 'service_order_detail_screen.dart';
import 'service_order_form_screen.dart';

/// Daftar pesanan servis dengan filter status.
///
/// Mekanik hanya menerima pesanan yang ditugaskan kepadanya dari backend.
class ServiceOrderListScreen extends StatefulWidget {
  const ServiceOrderListScreen({super.key, this.isActive = false});

  final bool isActive;

  @override
  State<ServiceOrderListScreen> createState() => _ServiceOrderListScreenState();
}

class _ServiceOrderListScreenState extends State<ServiceOrderListScreen> {
  List<ServiceOrderModel> _orders = const [];
  String? _statusFilter;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ServiceOrderListScreen oldWidget) {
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
      final data = await context
          .read<ServiceOrderService>()
          .list(status: _statusFilter);
      if (!mounted) return;
      setState(() {
        _orders = data;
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

  void _selectStatus(String? status) {
    if (_statusFilter == status) return;
    setState(() => _statusFilter = status);
    _load();
  }

  Future<void> _openForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ServiceOrderFormScreen()),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Pesanan servis berhasil dibuat');
      _load(silent: true);
    }
  }

  Future<void> _openDetail(ServiceOrderModel order) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderDetailScreen(orderId: order.id),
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
        title: const Text('Pesanan Servis'),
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
                'Buat servis',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            )
          : null,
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
                  onTap: () => _selectStatus(null),
                ),
                _StatusFilterChip(
                  label: 'Menunggu',
                  color: AppColors.orange,
                  selected: _statusFilter == ServiceStatus.waiting,
                  onTap: () => _selectStatus(ServiceStatus.waiting),
                ),
                _StatusFilterChip(
                  label: 'Dikerjakan',
                  color: AppColors.blue,
                  selected: _statusFilter == ServiceStatus.inProgress,
                  onTap: () => _selectStatus(ServiceStatus.inProgress),
                ),
                _StatusFilterChip(
                  label: 'Selesai',
                  color: AppColors.success,
                  selected: _statusFilter == ServiceStatus.done,
                  onTap: () => _selectStatus(ServiceStatus.done),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(silent: true),
              color: AppColors.blue,
              child: _buildBody(isAdmin),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(bool isAdmin) {
    if (_isLoading && _orders.isEmpty) {
      return const LoadingWidget(message: 'Memuat pesanan servis…');
    }

    if (_error != null && _orders.isEmpty) {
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

    if (_orders.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 380,
            child: EmptyState(
              icon: Icons.build_outlined,
              title: _statusFilter == null
                  ? 'Belum ada pesanan servis'
                  : 'Tidak ada servis ${ServiceStatus.label(_statusFilter!).toLowerCase()}',
              message: isAdmin
                  ? 'Buat pesanan servis baru untuk mulai mencatat pekerjaan.'
                  : 'Pesanan yang ditugaskan kepada Anda akan tampil di sini.',
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      itemCount: _orders.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            '${_orders.length} pesanan servis',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          );
        }
        final order = _orders[index - 1];
        return ServiceOrderTile(
          order: order,
          onTap: () => _openDetail(order),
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer_model.dart';
import '../../providers/customer_portal_provider.dart';
import '../../services/auth_service.dart';
import '../../services/customer_service.dart';
import '../../services/service_order_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/loading_widget.dart';
import 'customer_dashboard_screen.dart';
import 'customer_history_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_vehicles_screen.dart';

/// Portal pelanggan MotoFix.
///
/// Dua cara pemakaian:
/// - `CustomerPortalScreen(customer: ...)` — dibuka admin dari detail pelanggan
///   untuk melihat layanan dari sisi satu pelanggan tertentu.
/// - `CustomerPortalScreen.selfService()` — dashboard akun role `user`.
///   Profil dan seluruh data diambil backend berdasarkan token yang login,
///   sehingga pelanggan tidak dapat membuka data pelanggan lain.
class CustomerPortalScreen extends StatelessWidget {
  const CustomerPortalScreen({super.key, required this.customer})
      : selfService = false;

  const CustomerPortalScreen.selfService({super.key})
      : customer = null,
        selfService = true;

  final CustomerModel? customer;
  final bool selfService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CustomerPortalProvider>(
      create: (context) {
        final provider = CustomerPortalProvider(
          context.read<CustomerService>(),
          context.read<VehicleService>(),
          context.read<ServiceOrderService>(),
          context.read<AuthService>(),
          customerId: customer?.id,
          selfService: selfService,
        );
        provider.load();
        return provider;
      },
      child: _CustomerPortalShell(customerFallback: customer),
    );
  }
}

class _CustomerPortalShell extends StatefulWidget {
  const _CustomerPortalShell({required this.customerFallback});

  /// Profil dari admin (mode portal). Null pada mode self-service karena
  /// profil dimuat dari `/customers/me`.
  final CustomerModel? customerFallback;

  @override
  State<_CustomerPortalShell> createState() => _CustomerPortalShellState();
}

class _CustomerPortalShellState extends State<_CustomerPortalShell> {
  int _index = 0;

  void _selectTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<CustomerPortalProvider>();

    if (portal.isLoading && portal.customer == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Portal Pelanggan')),
        body: const LoadingWidget(message: 'Memuat data pelanggan…'),
      );
    }

    if (portal.error != null && portal.customer == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Portal Pelanggan')),
        body: ErrorStateWidget(
          message: portal.error!,
          onRetry: portal.load,
        ),
      );
    }

    final customer = portal.customer ?? widget.customerFallback;

    if (customer == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const LoadingWidget(message: 'Memuat data pelanggan…'),
      );
    }

    final pages = <Widget>[
      CustomerDashboardScreen(
        onOpenTab: _selectTab,
        customerFallback: customer,
      ),
      const CustomerVehiclesScreen(),
      const CustomerHistoryScreen(),
      const CustomerProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 0.7),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.two_wheeler_outlined),
                selectedIcon: Icon(Icons.two_wheeler_rounded),
                label: 'Kendaraan',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

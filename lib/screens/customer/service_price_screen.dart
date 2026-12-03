import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/service_price_model.dart';
import '../../providers/customer_portal_provider.dart';
import '../../services/catalog_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';
import 'customer_booking_screen.dart';

/// Daftar harga servis dari backend.
///
/// Setiap layanan dapat langsung dibooking; jenis servis yang dipilih
/// mengisi otomatis keluhan pada form booking yang sudah tersedia.
class ServicePriceScreen extends StatefulWidget {
  const ServicePriceScreen({super.key, required this.portal});

  final CustomerPortalProvider portal;

  @override
  State<ServicePriceScreen> createState() => _ServicePriceScreenState();
}

class _ServicePriceScreenState extends State<ServicePriceScreen> {
  late Future<List<ServicePriceModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ServicePriceModel>> _load() =>
      context.read<CatalogService>().services();

  Future<void> _refresh() async {
    final future = _load();
    setState(() => _future = future);
    await future.catchError((_) => const <ServicePriceModel>[]);
  }

  Future<void> _book(ServicePriceModel service) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerBookingScreen(
          portal: widget.portal,
          initialComplaint:
              'Booking servis: ${service.name}. Mohon periksa dan sesuaikan '
              'dengan kondisi motor.',
        ),
      ),
    );

    if (!mounted || created != true) return;
    showAppSnackBar(context, 'Permintaan servis berhasil dikirim');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Daftar Harga Servis')),
      body: FutureBuilder<List<ServicePriceModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Memuat daftar harga servis…');
          }

          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final services = snapshot.data ?? const <ServicePriceModel>[];

          return RefreshIndicator(
            onRefresh: _refresh,
            color: AppColors.blue,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                const _PriceHeader(),
                const SizedBox(height: 18),
                SectionHeader(
                  title: 'Pilihan layanan',
                  actionLabel: '${services.length} layanan',
                ),
                const SizedBox(height: 10),
                if (services.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'Daftar harga servis belum tersedia.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...services.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ServicePriceCard(
                        service: service,
                        onBook: () => _book(service),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PriceHeader extends StatelessWidget {
  const _PriceHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, Color(0xFF1E2E4F)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Color(0xFFBFDBFE),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Harga transparan',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Pilih layanan yang dibutuhkan, lalu booking langsung '
                  'tanpa perlu mengisi jenis servis manual.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color: Color(0xFFB6C2D9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServicePriceCard extends StatelessWidget {
  const _ServicePriceCard({required this.service, required this.onBook});

  final ServicePriceModel service;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final accent = _serviceColor(service.icon);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _serviceIcon(service.icon),
                  size: 23,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      service.description,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Harga mulai',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.currency(service.price),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CustomButton(
                label: 'Booking Servis',
                icon: Icons.add_circle_outline_rounded,
                height: 42,
                expanded: false,
                onPressed: onBook,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _serviceIcon(String key) {
  switch (key) {
    case 'regular':
      return Icons.build_circle_outlined;
    case 'light':
      return Icons.handyman_outlined;
    case 'complete':
      return Icons.construction_rounded;
    case 'cvt':
      return Icons.settings_suggest_outlined;
    case 'oil':
      return Icons.oil_barrel_outlined;
    case 'brake':
      return Icons.album_outlined;
    case 'spark_plug':
      return Icons.electric_bolt_outlined;
    case 'carburetor':
      return Icons.air_outlined;
    case 'inspection':
      return Icons.fact_check_outlined;
    case 'injection':
      return Icons.speed_outlined;
    default:
      return Icons.build_outlined;
  }
}

Color _serviceColor(String key) {
  switch (key) {
    case 'oil':
      return AppColors.warning;
    case 'brake':
      return AppColors.danger;
    case 'spark_plug':
      return AppColors.info;
    case 'inspection':
      return AppColors.success;
    default:
      return AppColors.blue;
  }
}

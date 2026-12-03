import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/customer_portal_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_row.dart';
import '../../widgets/loading_widget.dart';
import '../customers/customer_form_screen.dart';

/// Profil pelanggan pada portal pelanggan.
class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final portal = context.read<CustomerPortalProvider>();
    final customer = portal.customer;
    if (customer == null) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(
          customer: customer,
          selfService: portal.selfService,
        ),
      ),
    );
    if (!context.mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Profil berhasil diperbarui');
      await portal.load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final portal = context.watch<CustomerPortalProvider>();

    if (portal.isLoading && portal.customer == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Profil Pelanggan')),
        body: const LoadingWidget(message: 'Memuat profil…'),
      );
    }

    if (portal.error != null && portal.customer == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Profil Pelanggan')),
        body: ErrorStateWidget(
          message: portal.error!,
          onRetry: portal.load,
        ),
      );
    }

    final customer = portal.customer;
    if (customer == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Profil tidak tersedia',
          message: 'Data pelanggan tidak ditemukan.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(portal.selfService ? 'Profil Saya' : 'Profil Pelanggan'),
        actions: [
          IconButton(
            tooltip: 'Edit profil',
            onPressed: () => _edit(context),
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => portal.load(silent: true),
        color: AppColors.blue,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
              child: Column(
                children: [
                  Container(
                    height: 82,
                    width: 82,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.orange, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: 0.18),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      customer.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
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
                    customer.phone,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.orangeSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.two_wheeler_outlined,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Pelanggan MotoFix',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Informasi pelanggan'),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Column(
                children: [
                  InfoRow(
                    label: 'Nama lengkap',
                    value: customer.name,
                    icon: Icons.person_outline_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Telepon',
                    value: customer.phone,
                    icon: Icons.phone_outlined,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Email',
                    value: customer.email?.isNotEmpty == true
                        ? customer.email!
                        : 'Belum terhubung ke akun',
                    icon: Icons.mail_outline_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Alamat',
                    value: AppFormatters.orDash(customer.address),
                    icon: Icons.location_on_outlined,
                    isMultiline: true,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'ID pelanggan',
                    value: '#${customer.id}',
                    icon: Icons.numbers_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Terdaftar',
                    value: AppFormatters.date(customer.createdAt),
                    icon: Icons.calendar_today_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            CustomButton(
              label: 'Edit profil',
              icon: Icons.edit_outlined,
              outlined: true,
              onPressed: () => _edit(context),
            ),
            const SizedBox(height: 24),
            if (portal.selfService)
              CustomButton(
                label: 'Keluar dari akun',
                icon: Icons.logout_rounded,
                outlined: true,
                foregroundColor: AppColors.danger,
                onPressed: () async {
                  final confirmed = await showConfirmDialog(
                    context,
                    title: 'Keluar dari akun?',
                    message:
                        'Anda perlu login kembali untuk melihat data servis.',
                    confirmLabel: 'Ya, keluar',
                    destructive: true,
                  );
                  if (confirmed && context.mounted) {
                    await context.read<AuthProvider>().logout();
                  }
                },
              )
            else
              CustomButton(
                label: 'Tutup portal pelanggan',
                icon: Icons.close_rounded,
                outlined: true,
                foregroundColor: AppColors.danger,
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        ),
      ),
    );
  }
}

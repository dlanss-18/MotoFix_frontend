import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/info_row.dart';

/// Halaman profil: informasi akun, role, dan logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.isActive = false});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profil')),
      body: RefreshIndicator(
        onRefresh: auth.refreshProfile,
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
                      border: Border.all(
                        color: AppColors.orange,
                        width: 3,
                      ),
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
                      user?.initials ?? '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'Pengguna',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user?.email ?? '-',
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
                      color: auth.isAdmin
                          ? AppColors.orangeSoft
                          : AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          auth.isAdmin
                              ? Icons.admin_panel_settings_outlined
                              : Icons.handyman_outlined,
                          size: 14,
                          color: auth.isAdmin
                              ? AppColors.warning
                              : AppColors.blue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          user?.roleLabel ?? '-',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: auth.isAdmin
                                ? AppColors.warning
                                : AppColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Informasi akun'),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Column(
                children: [
                  InfoRow(
                    label: 'Nama lengkap',
                    value: user?.name ?? '-',
                    icon: Icons.person_outline_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Email',
                    value: user?.email ?? '-',
                    icon: Icons.mail_outline_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Role',
                    value: user?.roleLabel ?? '-',
                    icon: Icons.badge_outlined,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'ID pengguna',
                    value: user == null ? '-' : '#${user.id}',
                    icon: Icons.numbers_rounded,
                  ),
                  const Divider(),
                  InfoRow(
                    label: 'Terdaftar',
                    value: AppFormatters.date(user?.createdAt),
                    icon: Icons.calendar_today_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Aplikasi'),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, size: 20),
                    title: const Text(
                      'Tentang MotoFix',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    subtitle: const Text(
                      'Smart Workshop Management v1.0',
                      style: TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => _showAbout(context),
                  ),
                  const Divider(indent: 54),
                  ListTile(
                    leading: const Icon(Icons.dns_outlined, size: 20),
                    title: const Text(
                      'Alamat API',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      ApiConfig.baseUrl,
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Koneksi backend'),
                        content: Text(
                          'Aplikasi terhubung ke:\n${ApiConfig.baseUrl}\n\n'
                          'Ubah saat menjalankan aplikasi dengan:\n'
                          'flutter run '
                          '--dart-define=API_BASE_URL=<url>/api',
                          style: const TextStyle(fontSize: 12.5, height: 1.6),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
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
                      'Anda perlu login kembali untuk mengakses data bengkel.',
                  confirmLabel: 'Ya, keluar',
                  destructive: true,
                );
                if (confirmed && context.mounted) {
                  await context.read<AuthProvider>().logout();
                }
              },
            ),
            const SizedBox(height: 18),
            const Center(
              child: AppLogo(
                size: 22,
                dark: false,
                showWordmark: true,
                wordmarkColor: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'MotoFix',
      applicationVersion: '1.0.0',
      applicationIcon: const AppLogo(size: 44, dark: false),
      applicationLegalese: 'Smart Workshop Management',
      children: const [
        SizedBox(height: 12),
        Text(
          'Aplikasi manajemen bengkel motor untuk mengelola pelanggan, '
          'kendaraan, pesanan servis, dan mekanik.',
          style: TextStyle(fontSize: 12.5, height: 1.5),
        ),
      ],
    );
  }
}

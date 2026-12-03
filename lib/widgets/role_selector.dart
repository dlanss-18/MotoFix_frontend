import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Satu pilihan role pada [RoleSelector].
class RoleOption {
  const RoleOption({
    required this.value,
    required this.label,
    required this.icon,
  });

  /// Nilai role sesuai backend: `admin`, `mekanik`, atau `user`.
  final String value;
  final String label;
  final IconData icon;
}

/// Pilihan role yang sama dipakai di halaman login dan register.
const List<RoleOption> kRoleOptions = [
  RoleOption(
    value: 'admin',
    label: 'Admin',
    icon: Icons.admin_panel_settings_outlined,
  ),
  RoleOption(
    value: 'mekanik',
    label: 'Mekanik',
    icon: Icons.build_outlined,
  ),
  RoleOption(
    value: 'user',
    label: 'Pelanggan',
    icon: Icons.person_outline_rounded,
  ),
];

/// Label tampilan untuk nilai role backend.
String roleLabelOf(String? role) {
  for (final option in kRoleOptions) {
    if (option.value == role) return option.label;
  }
  return role ?? '-';
}

/// Penjelasan singkat hak akses untuk tiap role.
String roleDescriptionOf(String? role) {
  switch (role) {
    case 'admin':
      return 'Kelola pelanggan, kendaraan, pesanan servis, dan data mekanik.';
    case 'mekanik':
      return 'Kerjakan servis dan perbarui status pengerjaan kendaraan.';
    case 'user':
      return 'Booking servis, simpan kendaraan, dan pantau riwayat perawatan.';
    default:
      return 'Pilih jenis akun yang terdaftar agar Anda masuk ke halaman '
          'yang tepat.';
  }
}

/// Pemilih role berbentuk tiga kartu (Admin / Mekanik / Pelanggan).
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.label = 'Masuk sebagai',
  });

  final String? selected;
  final ValueChanged<String> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < kRoleOptions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _RoleTile(
                  option: kRoleOptions[i],
                  isSelected: kRoleOptions[i].value == selected,
                  onTap: () => onChanged(kRoleOptions[i].value),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Keterangan ringkas di bawah [RoleSelector] tentang akses role terpilih.
class RoleHint extends StatelessWidget {
  const RoleHint({super.key, required this.selected});

  final String? selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 28,
            width: 28,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              size: 15,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected == null
                      ? 'Pilih jenis akun'
                      : 'Akses ${roleLabelOf(selected)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  roleDescriptionOf(selected),
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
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

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final RoleOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.blue : AppColors.textSecondary;

    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.blueSoft : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.blue : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(option.icon, size: 19, color: color),
              const SizedBox(height: 5),
              Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.blue : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

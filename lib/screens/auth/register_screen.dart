import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/role_selector.dart';

/// Registrasi MotoFix: pelanggan, admin, atau mekanik.
///
/// Role dipilih di form lalu divalidasi backend. Akun pelanggan (`user`)
/// otomatis mendapat profil customer; akun admin/mekanik hanya dibuat bila
/// kode undangan staf yang dikirim cocok dengan `STAFF_INVITE_CODE` di server.
/// Nomor telepon pelanggan dilengkapi setelah login lewat Edit Profil
/// (`PUT /api/customers/me`).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _inviteController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;
  String _passwordText = '';

  /// Default pelanggan; admin/mekanik wajib kode undangan.
  String _selectedRole = 'user';

  bool get _needsInvite => _selectedRole != 'user';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final error = await context.read<AuthProvider>().register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _selectedRole,
          inviteCode: _needsInvite ? _inviteController.text.trim() : null,
        );

    if (!mounted) return;
    if (error == null) {
      // RootGate sudah menampilkan dashboard sesuai role; tutup halaman ini.
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daftar Akun'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Buat akun MotoFix',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Satu akun untuk semua peran di bengkel. Pelanggan dapat '
                    'booking servis dan memantau motor; admin dan mekanik '
                    'memerlukan kode undangan dari pemilik bengkel.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _RegisterChip(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Akun langsung aktif',
                      ),
                      _RegisterChip(
                        icon: Icons.lock_outline_rounded,
                        label: 'Password terenkripsi',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: 0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          RoleSelector(
                            label: 'Daftar sebagai',
                            selected: _selectedRole,
                            onChanged: (role) => setState(() {
                              _selectedRole = role;
                              _error = null;
                            }),
                          ),
                          const SizedBox(height: 10),
                          RoleHint(selected: _selectedRole),
                          const SizedBox(height: 18),
                          CustomTextField(
                            controller: _nameController,
                            label: 'Nama lengkap',
                            hint: 'Contoh: Andi Wijaya',
                            prefixIcon: Icons.person_outline_rounded,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            validator: AppValidators.name,
                            isRequired: true,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _emailController,
                            label: 'Email',
                            hint: 'nama@email.com',
                            prefixIcon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            validator: AppValidators.email,
                            isRequired: true,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _passwordController,
                            label: 'Password',
                            hint: 'Minimal 6 karakter',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            onChanged: (value) =>
                                setState(() => _passwordText = value),
                            validator: AppValidators.password,
                            isRequired: true,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PasswordRules(password: _passwordText),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _confirmController,
                            label: 'Konfirmasi password',
                            hint: 'Ulangi password',
                            prefixIcon: Icons.lock_reset_rounded,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            validator: (value) => AppValidators.confirmPassword(
                              value,
                              _passwordController.text,
                            ),
                            isRequired: true,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                          ),
                          if (_needsInvite) ...[
                            const SizedBox(height: 16),
                            const _InviteNote(),
                            const SizedBox(height: 10),
                            CustomTextField(
                              controller: _inviteController,
                              label: 'Kode undangan staf',
                              hint: 'Diberikan pemilik bengkel',
                              prefixIcon: Icons.vpn_key_outlined,
                              textInputAction: TextInputAction.next,
                              isRequired: true,
                              validator: (value) {
                                if (!_needsInvite) return null;
                                if ((value ?? '').trim().isEmpty) {
                                  return 'Kode undangan wajib diisi untuk '
                                      'akun ${roleLabelOf(_selectedRole)}.';
                                }
                                return null;
                              },
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.redSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: AppColors.danger,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.45,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          CustomButton(
                            label:
                                'Daftar sebagai ${roleLabelOf(_selectedRole)}',
                            icon: Icons.person_add_alt_1_rounded,
                            isLoading: auth.isSubmitting,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Sudah punya akun?',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Masuk di sini'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterChip extends StatelessWidget {
  const _RegisterChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.success),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordRules extends StatelessWidget {
  const _PasswordRules({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        _rule('Minimal 6 karakter', password.length >= 6),
        _rule(
          'Maksimal 72 karakter',
          password.isNotEmpty && password.length <= 72,
        ),
      ],
    );
  }

  Widget _rule(String text, bool passed) {
    final color = passed ? AppColors.success : AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(fontSize: 10.5, color: color),
        ),
      ],
    );
  }
}

class _InviteNote extends StatelessWidget {
  const _InviteNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.key_rounded,
            size: 15,
            color: AppColors.warning,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kode undangan hanya diberikan pemilik bengkel kepada staf '
              'resmi. Tanpa kode yang benar, akun admin/mekanik tidak akan '
              'dibuat.',
              style: TextStyle(
                fontSize: 10.5,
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

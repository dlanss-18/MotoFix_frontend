import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/service_order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/service_order_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../utils/photo_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/info_row.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/photo_field.dart';
import '../../widgets/status_badge.dart';
import 'service_order_form_screen.dart';

/// Detail pesanan servis.
class ServiceOrderDetailScreen extends StatefulWidget {
  const ServiceOrderDetailScreen({
    super.key,
    required this.orderId,
    this.readOnly = false,
  });

  final int orderId;

  /// Menyembunyikan aksi admin/status, dipakai portal pelanggan.
  final bool readOnly;

  @override
  State<ServiceOrderDetailScreen> createState() =>
      _ServiceOrderDetailScreenState();
}

class _ServiceOrderDetailScreenState extends State<ServiceOrderDetailScreen> {
  ServiceOrderModel? _order;
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final order =
          await context.read<ServiceOrderService>().detail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ServiceOrderFormScreen(orderId: widget.orderId),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      showAppSnackBar(context, 'Pesanan servis berhasil diperbarui');
      _load();
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus pesanan servis?',
      message:
          'Pesanan servis dan foto pekerjaannya akan dihapus permanen.',
      confirmLabel: 'Ya, hapus',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await context.read<ServiceOrderService>().delete(widget.orderId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  Future<void> _updateStatus(ServiceOrderModel order) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _StatusUpdateSheet(
        order: order,
        isAdmin: context.read<AuthProvider>().isAdmin,
      ),
    );

    if (!mounted) return;
    if (changed == true) {
      showAppSnackBar(context, 'Status servis berhasil diperbarui');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;
    final order = _order;
    final canUpdateStatus = order != null &&
        (isAdmin ||
            (auth.user != null && order.mechanicId == auth.user!.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
        actions: [
          if (!widget.readOnly && isAdmin && order != null)
            IconButton(
              tooltip: 'Edit pesanan',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          if (!widget.readOnly && isAdmin && order != null)
            IconButton(
              tooltip: 'Hapus pesanan',
              onPressed: _isDeleting ? null : _delete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: canUpdateStatus && !widget.readOnly
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.card,
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 0.7),
                ),
              ),
              child: SafeArea(
                top: false,
                child: CustomButton(
                  label: 'Perbarui status servis',
                  icon: Icons.sync_rounded,
                  onPressed: () => _updateStatus(_order!),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingWidget(message: 'Memuat detail pesanan…');
    }

    if (_error != null && _order == null) {
      return ErrorStateWidget(message: _error!, onRetry: _load);
    }

    final order = _order!;
    final statusColor = AppColors.forServiceStatus(order.status);

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.blue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.two_wheeler_rounded,
                        color: statusColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.plateNumber?.toUpperCase() ?? 'Kendaraan',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${order.vehicleName} • ${order.year ?? '-'}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: order.status),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Biaya servis',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppFormatters.currency(order.cost),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Keluhan kendaraan'),
                const SizedBox(height: 8),
                Text(
                  order.complaint,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.6,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow(
                  label: 'Pelanggan',
                  value: AppFormatters.orDash(order.customerName),
                  icon: Icons.person_outline_rounded,
                ),
                const Divider(),
                InfoRow(
                  label: 'Telepon',
                  value: AppFormatters.orDash(order.customerPhone),
                  icon: Icons.phone_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Mekanik',
                  value: AppFormatters.orDash(order.mechanicName),
                  icon: Icons.handyman_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Tanggal servis',
                  value: AppFormatters.longDate(order.serviceDate),
                  icon: Icons.calendar_today_outlined,
                ),
                const Divider(),
                InfoRow(
                  label: 'Dibuat pada',
                  value: AppFormatters.date(order.createdAt),
                  icon: Icons.schedule_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Foto pekerjaan'),
          const SizedBox(height: 10),
          if (order.photoUrl == null)
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  const Icon(
                    Icons.image_not_supported_outlined,
                    size: 26,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada foto pekerjaan',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: () => _previewPhoto(context, order.photoUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  order.photoUrl!,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 160,
                    color: AppColors.slateSoft,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: AppColors.textSecondary,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _previewPhoto(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(30),
                    child: Icon(Icons.broken_image_outlined, size: 34),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet pembaruan status. Biaya servis tampil untuk admin, dan juga untuk
/// mekanik ketika status diubah menjadi "selesai" agar pesanan selesai punya
/// harga.
class _StatusUpdateSheet extends StatefulWidget {
  const _StatusUpdateSheet({required this.order, required this.isAdmin});

  final ServiceOrderModel order;
  final bool isAdmin;

  @override
  State<_StatusUpdateSheet> createState() => _StatusUpdateSheetState();
}

class _StatusUpdateSheetState extends State<_StatusUpdateSheet> {
  late String _status;
  late final TextEditingController _costController;
  PickedPhoto? _pickedPhoto;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _status = widget.order.status;
    _costController = TextEditingController(
      text: widget.order.cost % 1 == 0
          ? widget.order.cost.toInt().toString()
          : widget.order.cost.toString(),
    );
  }

  @override
  void dispose() {
    _costController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await pickPhoto(context);
      if (photo == null || !mounted) return;
      setState(() => _pickedPhoto = photo);
    } on PhotoPickException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    }
  }

  /// Biaya hanya relevan bagi admin, atau saat mekanik menandai selesai.
  bool get _showCost =>
      widget.isAdmin || _status == ServiceStatus.done;

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });

    num? cost;
    if (_showCost) {
      final text = _costController.text.trim();
      if (_status == ServiceStatus.done && text.isEmpty) {
        setState(() {
          _isSaving = false;
          _error = 'Biaya servis wajib diisi saat menandai pesanan selesai';
        });
        return;
      }
      final costError = AppValidators.cost(text);
      if (costError != null) {
        setState(() {
          _isSaving = false;
          _error = costError;
        });
        return;
      }
      cost = text.isEmpty
          ? 0
          : double.parse(text.replaceAll('.', '').replaceAll(',', '.'));
      if (_status == ServiceStatus.done && cost <= 0) {
        setState(() {
          _isSaving = false;
          _error = 'Biaya servis harus lebih dari 0 saat pesanan selesai';
        });
        return;
      }
    }

    try {
      await context.read<ServiceOrderService>().updateStatus(
            widget.order.id,
            status: _status,
            cost: cost,
            photoBytes: _pickedPhoto?.bytes,
            photoName: _pickedPhoto?.name,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error.fieldErrors.isNotEmpty
            ? error.fieldErrors.first
            : error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  height: 4,
                  width: 36,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Perbarui status servis',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.order.plateNumber ?? 'Kendaraan'} • '
                '${widget.order.vehicleName}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  prefixIcon: Icon(Icons.flag_outlined, size: 19),
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                items: ServiceStatus.all
                    .map(
                      (status) => DropdownMenuItem<String>(
                        value: status,
                        child: Text(ServiceStatus.label(status)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _status = value);
                },
              ),
              if (_showCost) ...[
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _costController,
                  label: 'Biaya servis',
                  hint: '0',
                  prefixIcon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                  isRequired: _status == ServiceStatus.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                ),
                if (_status == ServiceStatus.done) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Isi total biaya servis sebelum menyimpan status selesai.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 18),
              PhotoField(
                label: 'Foto pekerjaan (opsional)',
                picked: _pickedPhoto,
                existingUrl: widget.order.photoUrl,
                onPick: _pickPhoto,
                onRemove: _pickedPhoto == null
                    ? null
                    : () => setState(() => _pickedPhoto = null),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.danger,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              CustomButton(
                label: 'Simpan perubahan',
                icon: Icons.save_outlined,
                isLoading: _isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

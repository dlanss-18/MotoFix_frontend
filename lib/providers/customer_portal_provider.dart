import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/customer_model.dart';
import '../models/service_order_model.dart';
import '../models/user_model.dart';
import '../models/vehicle_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/customer_service.dart';
import '../services/service_order_service.dart';
import '../services/vehicle_service.dart';

/// State portal pelanggan dalam dua mode:
///
/// 1. [selfService] = false — dibuka admin dari detail pelanggan untuk
///    menampilkan data satu pelanggan (`GET /customers/:id`). Booking memakai
///    endpoint admin dan mewajibkan pemilihan mekanik.
/// 2. [selfService] = true — dipakai akun role `user`. Identitas pelanggan
///    diambil dari token lewat `GET /customers/me`, kendaraan & pesanan sudah
///    dibatasi backend ke data milik akun tersebut, dan booking memakai
///    `POST /service-orders/bookings` tanpa memilih mekanik.
class CustomerPortalProvider extends ChangeNotifier {
  CustomerPortalProvider(
    this._customerService,
    this._vehicleService,
    this._orderService,
    this._authService, {
    this.customerId,
    this.selfService = false,
  });

  /// Null pada mode [selfService] karena backend yang menentukan pelanggan.
  final int? customerId;
  final bool selfService;
  final CustomerService _customerService;
  final VehicleService _vehicleService;
  final ServiceOrderService _orderService;
  final AuthService _authService;

  CustomerModel? _customer;
  List<VehicleModel> _vehicles = const [];
  List<ServiceOrderModel> _orders = const [];
  List<MechanicModel> _mechanics = const [];

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _error;

  CustomerModel? get customer => _customer;
  List<VehicleModel> get vehicles => _vehicles;
  List<ServiceOrderModel> get orders => _orders;
  List<MechanicModel> get mechanics => _mechanics;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;

  List<ServiceOrderModel> get activeOrders =>
      _orders.where((order) => !order.isDone).toList(growable: false);

  List<ServiceOrderModel> get doneOrders =>
      _orders.where((order) => order.isDone).toList(growable: false);

  List<ServiceOrderModel> get latestOrders =>
      _orders.take(3).toList(growable: false);

  num get totalCompletedCost => doneOrders.fold<num>(
        0,
        (total, order) => total + order.cost,
      );

  VehicleModel? get primaryVehicle => _vehicles.isEmpty ? null : _vehicles.first;

  /// Memuat ulang seluruh data portal. [silent] dipakai saat pull-to-refresh
  /// agar konten lama tetap terlihat.
  Future<void> load({bool silent = false}) async {
    if (silent) {
      _isRefreshing = true;
    } else {
      _isLoading = true;
    }
    _error = null;
    notifyListeners();

    try {
      final customer = selfService
          ? await _customerService.me()
          : await _customerService.detail(customerId!);
      final allOrders = await _orderService.list();

      final vehicleIds = customer.vehicles.map((v) => v.id).toSet();
      final customerOrders = allOrders
          .where(
            (order) =>
                order.customerId == customer.id ||
                vehicleIds.contains(order.vehicleId),
          )
          .toList()
        ..sort((a, b) {
          final byDate = b.serviceDate.compareTo(a.serviceDate);
          return byDate != 0 ? byDate : b.id.compareTo(a.id);
        });

      // Daftar mekanik untuk dropdown penugasan (admin) sekaligus pilihan
      // mekanik yang sudah terdaftar saat pelanggan booking.
      var mechanics = <MechanicModel>[];
      try {
        mechanics = await _authService.mechanics();
      } on ApiException {
        mechanics = <MechanicModel>[];
      }

      _customer = customer;
      _vehicles = customer.vehicles;
      _orders = customerOrders;
      _mechanics = mechanics;
      _isLoading = false;
      _isRefreshing = false;
    } on ApiException catch (error) {
      _isLoading = false;
      _isRefreshing = false;
      _error = error.message;
    } catch (_) {
      _isLoading = false;
      _isRefreshing = false;
      _error = 'Gagal memuat data pelanggan.';
    }

    notifyListeners();
  }

  /// Mengambil satu kendaraan beserta riwayat servisnya langsung dari backend.
  Future<VehicleModel> vehicleDetail(int id) => _vehicleService.detail(id);

  /// Membuat pesanan servis atas nama pelanggan.
  ///
  /// Mode admin memakai `POST /service-orders` (mekanik wajib dipilih). Mode
  /// self-service memakai `POST /service-orders/bookings`; `mechanicId` boleh
  /// dipilih pelanggan atau dibiarkan kosong agar ditentukan bengkel.
  Future<ServiceOrderModel> createBooking({
    required int vehicleId,
    required String complaint,
    required DateTime serviceDate,
    int? mechanicId,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final ServiceOrderModel order;

    if (selfService) {
      // Pelanggan: `mechanic_id` opsional, kosong = ditentukan bengkel.
      order = await _orderService.createBooking(
        vehicleId: vehicleId,
        mechanicId: mechanicId,
        complaint: complaint,
        serviceDate: serviceDate,
        photoBytes: photoBytes,
        photoName: photoName,
      );
    } else {
      if (mechanicId == null) {
        throw ApiException('Pilih mekanik yang akan menangani servis');
      }

      order = await _orderService.create(
        vehicleId: vehicleId,
        mechanicId: mechanicId,
        complaint: complaint,
        serviceDate: serviceDate,
        status: ServiceStatus.waiting,
        cost: 0,
        photoBytes: photoBytes,
        photoName: photoName,
      );
    }

    // Muat ulang di background: layar booking tidak perlu menunggu dua request
    // tambahan (profil pelanggan + daftar pesanan) sebelum ditutup.
    unawaited(load(silent: true));
    return order;
  }
}

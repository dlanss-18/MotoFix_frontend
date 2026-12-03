import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:motofix/main.dart';
import 'package:motofix/providers/auth_provider.dart';
import 'package:motofix/services/api_service.dart';
import 'package:motofix/services/auth_service.dart';
import 'package:motofix/services/customer_service.dart';
import 'package:motofix/services/service_order_service.dart';
import 'package:motofix/services/token_storage.dart';
import 'package:motofix/services/vehicle_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}

http.Response _ok(dynamic data) {
  return http.Response(
    jsonEncode({'success': true, 'message': 'OK', 'data': data}),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('login role user membuka portal pelanggan, bukan dashboard staf',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});

    final client = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/auth/login')) {
        return _ok({
          'user': {
            'id': 9,
            'name': 'Andi Pelanggan',
            'email': 'andi@motofix.test',
            'role': 'user',
          },
          'token': 'user-token',
        });
      }

      if (path.endsWith('/customers/me')) {
        return _ok({
          'id': 5,
          'user_id': 9,
          'name': 'Andi Pelanggan',
          'phone': '081298765432',
          'email': 'andi@motofix.test',
          'address': 'Jl. Uji 1',
          'created_at': '2026-11-25T00:00:00.000Z',
          'vehicle_count': 1,
          'vehicles': [
            {
              'id': 11,
              'customer_id': 5,
              'plate_number': 'B 9876 TEST',
              'brand': 'Honda',
              'model': 'Vario',
              'year': 2022,
              'photo': null,
              'created_at': '2026-11-25T00:00:00.000Z',
            },
          ],
        });
      }

      if (path.endsWith('/service-orders')) {
        return _ok([
          {
            'id': 3,
            'vehicle_id': 11,
            'plate_number': 'B 9876 TEST',
            'brand': 'Honda',
            'model': 'Vario',
            'year': 2022,
            'customer_id': 5,
            'customer_name': 'Andi Pelanggan',
            'mechanic_id': null,
            'complaint': 'Mesin kasar saat digas',
            'service_date': '2026-11-30',
            'status': 'menunggu',
            'cost': 0,
            'photo': null,
            'created_at': '2026-11-25T00:00:00.000Z',
          },
        ]);
      }

      // Admin/mekanik hanya endpoint staf: tidak boleh dipanggil role user.
      if (path.endsWith('/auth/mechanics') || path.endsWith('/customers')) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Akses ditolak'}),
          403,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response(
        jsonEncode({'success': false, 'message': 'Tidak ditemukan'}),
        404,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final api = ApiService(client: client);
    final auth = AuthProvider(
      apiService: api,
      authService: AuthService(api),
      tokenStorage: _MemoryTokenStore(),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiService>.value(value: api),
          Provider<AuthService>(create: (_) => AuthService(api)),
          Provider<CustomerService>(create: (_) => CustomerService(api)),
          Provider<VehicleService>(create: (_) => VehicleService(api)),
          Provider<ServiceOrderService>(create: (_) => ServiceOrderService(api)),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ],
        child: const MotoFixApp(),
      ),
    );

    auth.init();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pelanggan'));
    await tester.pump();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'andi@motofix.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'rahasia123');
    await tester.pump();
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(auth.isCustomer, isTrue);

    // Portal pelanggan mandiri, bukan MainShell admin/mekanik.
    expect(find.text('Portal Pelanggan'), findsOneWidget);
    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Riwayat'), findsWidgets);
    expect(find.text('B 9876 TEST'), findsWidgets);
    expect(find.text('Dashboard'), findsNothing);
  });
}

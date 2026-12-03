import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:motofix/models/customer_model.dart';
import 'package:motofix/providers/auth_provider.dart';
import 'package:motofix/screens/customer/customer_portal_screen.dart';
import 'package:motofix/services/api_service.dart';
import 'package:motofix/services/auth_service.dart';
import 'package:motofix/services/customer_service.dart';
import 'package:motofix/services/service_order_service.dart';
import 'package:motofix/services/vehicle_service.dart';
import 'package:provider/provider.dart';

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

  testWidgets('portal pelanggan hanya menampilkan data pelanggan terkait',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final client = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/customers/7')) {
        return _ok({
          'id': 7,
          'name': 'Andi Wijaya',
          'phone': '081234567890',
          'address': 'Jl. Merdeka No. 10',
          'created_at': '2026-11-20T10:00:00.000Z',
          'vehicle_count': 1,
          'vehicles': [
            {
              'id': 11,
              'customer_id': 7,
              'plate_number': 'B 1234 XY',
              'brand': 'Honda',
              'model': 'Beat',
              'year': 2021,
              'photo': null,
              'created_at': '2026-11-20T10:00:00.000Z',
            },
          ],
        });
      }

      if (path.endsWith('/service-orders')) {
        return _ok([
          {
            'id': 1,
            'vehicle_id': 11,
            'plate_number': 'B 1234 XY',
            'brand': 'Honda',
            'model': 'Beat',
            'year': 2021,
            'customer_id': 7,
            'customer_name': 'Andi Wijaya',
            'customer_phone': '081234567890',
            'mechanic_id': 2,
            'mechanic_name': 'Budi',
            'complaint': 'Mesin berbunyi kasar',
            'service_date': '2026-11-22',
            'status': 'dikerjakan',
            'cost': 0,
            'photo': null,
            'created_at': '2026-11-22T08:00:00.000Z',
          },
          {
            'id': 2,
            'vehicle_id': 99,
            'plate_number': 'B 9999 ZZ',
            'brand': 'Yamaha',
            'model': 'NMAX',
            'year': 2022,
            'customer_id': 8,
            'customer_name': 'Pelanggan Lain',
            'mechanic_id': 2,
            'mechanic_name': 'Budi',
            'complaint': 'Ganti oli',
            'service_date': '2026-11-23',
            'status': 'menunggu',
            'cost': 0,
            'photo': null,
            'created_at': '2026-11-23T08:00:00.000Z',
          },
        ]);
      }

      if (path.endsWith('/auth/mechanics')) {
        return _ok([
          {'id': 2, 'name': 'Budi', 'email': 'budi@motofix.local'},
        ]);
      }

      return http.Response(
        jsonEncode({'success': false, 'message': 'Tidak ditemukan'}),
        404,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final api = ApiService(client: client);
    final auth = AuthProvider(apiService: api, authService: AuthService(api));
    const customer = CustomerModel(
      id: 7,
      name: 'Andi Wijaya',
      phone: '081234567890',
      address: 'Jl. Merdeka No. 10',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiService>.value(value: api),
          Provider<AuthService>(create: (_) => AuthService(api)),
          Provider<CustomerService>(create: (_) => CustomerService(api)),
          Provider<VehicleService>(create: (_) => VehicleService(api)),
          Provider<ServiceOrderService>(
            create: (_) => ServiceOrderService(api),
          ),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ],
        child: const MaterialApp(
          home: CustomerPortalScreen(customer: customer),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Andi Wijaya'), findsOneWidget);
    expect(find.text('B 1234 XY'), findsWidgets);
    expect(find.text('B 9999 ZZ'), findsNothing);
    expect(find.text('Status servis terbaru'), findsOneWidget);
    expect(find.text('Dikerjakan'), findsOneWidget);

    // Tab riwayat memakai data yang sama tanpa kebocoran pelanggan lain.
    await tester.tap(find.text('Riwayat').last);
    await tester.pumpAndSettle();
    expect(find.text('1 pesanan servis'), findsOneWidget);
    expect(find.text('B 9999 ZZ'), findsNothing);
  });
}

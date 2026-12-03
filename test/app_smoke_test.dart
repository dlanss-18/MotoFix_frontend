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

/// Token disimpan di memori agar widget test tidak memanggil plugin platform.
class _MemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}

http.Response _ok(Map<String, dynamic> data) {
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

  testWidgets('login dan dashboard tampil tanpa error pada ukuran ponsel',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});

    final client = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/auth/login') && request.method == 'POST') {
        return _ok({
          'user': {
            'id': 1,
            'name': 'Admin QA',
            'email': 'admin@motofix.local',
            'role': 'admin',
          },
          'token': 'test-token',
        });
      }
      if (path.endsWith('/auth/profile')) {
        return _ok({
          'user': {
            'id': 1,
            'name': 'Admin QA',
            'email': 'admin@motofix.local',
            'role': 'admin',
          },
        });
      }
      if (path.endsWith('/customers') ||
          path.endsWith('/vehicles') ||
          path.endsWith('/service-orders') ||
          path.endsWith('/auth/mechanics')) {
        return _ok({});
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

    expect(find.text('Masuk'), findsOneWidget);

    await tester.tap(find.text('Admin'));
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin@motofix.local');
    await tester.enterText(fields.at(1), 'admin123');
    await tester.pump();

    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Admin QA'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);

    // Buka tab pelanggan dan pastikan empty state tampil.
    await tester.tap(find.text('Pelanggan').last);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pelanggan'), findsOneWidget);
  });
}

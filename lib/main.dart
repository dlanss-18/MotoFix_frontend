import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/customer/customer_portal_screen.dart';
import 'screens/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/catalog_service.dart';
import 'services/customer_service.dart';
import 'services/service_order_service.dart';
import 'services/vehicle_service.dart';
import 'utils/session_events.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  final api = ApiService();
  final authProvider = AuthProvider(
    apiService: api,
    authService: AuthService(api),
  );

  // Setiap respons 401 membuat sesi berakhir dan kembali ke login.
  api.onUnauthorized = authProvider.handleSessionExpired;

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: api),
        Provider<AuthService>(create: (_) => AuthService(api)),
        Provider<CustomerService>(create: (_) => CustomerService(api)),
        Provider<VehicleService>(create: (_) => VehicleService(api)),
        Provider<ServiceOrderService>(create: (_) => ServiceOrderService(api)),
        Provider<CatalogService>(create: (_) => CatalogService(api)),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ],
      child: const MotoFixApp(),
    ),
  );

  // Dimulai setelah UI pertama tampil agar splash terlihat.
  authProvider.init();
}

class MotoFixApp extends StatelessWidget {
  const MotoFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MotoFix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      navigatorKey: SessionEvents.navigatorKey,
      scaffoldMessengerKey: SessionEvents.messengerKey,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _RootGate(),
    );
  }
}

/// Menentukan halaman berdasarkan status autentikasi dan role akun.
///
/// Navigasi berasal dari role yang dikirim backend saat login / validasi
/// token (`/auth/profile`), bukan dari pilihan pengguna di aplikasi:
///   - admin   → dashboard admin (MainShell)
///   - mekanik → dashboard mekanik (MainShell, tampilan tugas saya)
///   - user    → dashboard pelanggan (portal mandiri)
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final Widget page;
        switch (auth.status) {
          case AuthStatus.unknown:
            page = const SplashScreen(key: ValueKey('splash'));
            break;
          case AuthStatus.authenticated:
            final user = auth.user;
            if (user == null) {
              page = const SplashScreen(key: ValueKey('splash'));
            } else if (user.isCustomer) {
              page = const CustomerPortalScreen.selfService(
                key: ValueKey('customer'),
              );
            } else if (user.isAdmin || user.isMechanic) {
              page = const MainShell(key: ValueKey('main'));
            } else {
              page = const _UnsupportedRoleScreen(
                key: ValueKey('unsupported-role'),
              );
            }
            break;
          case AuthStatus.unauthenticated:
            page = const LoginScreen(key: ValueKey('login'));
            break;
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: page,
        );
      },
    );
  }
}

/// Pengaman bila backend mengirim role di luar admin/mekanik/user.
class _UnsupportedRoleScreen extends StatelessWidget {
  const _UnsupportedRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block_rounded, size: 42),
              const SizedBox(height: 12),
              const Text(
                'Role akun tidak dikenali',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hubungi admin bengkel untuk memperbaiki role akun Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 18),
              TextButton(
                onPressed: () => context.read<AuthProvider>().logout(),
                child: const Text('Kembali ke login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

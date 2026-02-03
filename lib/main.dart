import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/api_config.dart';
import 'providers/auth_provider.dart';
import 'router/app_router.dart';
import 'services/admin_service.dart';
import 'services/api_client.dart';
import 'services/annonce_service.dart';
import 'services/cart_service.dart';
import 'services/credit_service.dart';
import 'services/profile_service.dart';
import 'services/tarif_service.dart';
import 'widgets/admin_notification_wrapper.dart';

final _authProvider = AuthProvider();
final _appRouter = AppRouter.createRouter(_authProvider);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[API] Backend: $apiUrl');
  runApp(const VestiSenApp());
}

class VestiSenApp extends StatelessWidget {
  const VestiSenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ProxyProvider<AuthProvider, ApiClient>(
          update: (_, auth, __) => auth.apiClient,
        ),
        ProxyProvider<ApiClient, AnnonceService>(
          update: (_, client, __) => AnnonceService(client),
        ),
        ProxyProvider<ApiClient, AdminService>(
          update: (_, client, __) => AdminService(client),
        ),
        ProxyProvider<ApiClient, CartService>(
          update: (_, client, __) => CartService(client),
        ),
        ProxyProvider<ApiClient, TarifService>(
          update: (_, client, __) => TarifService(client),
        ),
        ProxyProvider<ApiClient, CreditService>(
          update: (_, client, __) => CreditService(client),
        ),
        ProxyProvider<ApiClient, ProfileService>(
          update: (_, client, __) => ProfileService(client),
        ),
      ],
      child: MaterialApp.router(
        title: 'Vendit',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        routerConfig: _appRouter,
        builder: (context, child) => AdminNotificationWrapper(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

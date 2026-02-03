import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initAndRedirect());
  }

  Future<void> _initAndRedirect() async {
    final auth = context.read<AuthProvider>();
    try {
      await auth.init();
    } catch (_) {
      // En cas d'erreur (ex. stockage), on considère non connecté
    }
    if (!mounted) return;
    _redirect(auth);
  }

  void _redirect(AuthProvider auth) {
    if (auth.loading) return;
    if (auth.isAuthenticated) {
      if (auth.user?.isAdmin == true) {
        context.go('/admin');
      } else {
        context.go('/home');
      }
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'web/icons/logo_vendit.png',
              height: 120,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.store, size: 80, color: Colors.teal),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

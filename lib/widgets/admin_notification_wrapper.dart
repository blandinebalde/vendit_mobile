import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/admin_service.dart';

/// Affiche une notification (SnackBar) lorsque un admin est connecté et qu'il y a des annonces en attente d'approbation.
/// Vérifie périodiquement (toutes les 2 min) et à chaque fois qu'une annonce est en attente.
class AdminNotificationWrapper extends StatefulWidget {
  const AdminNotificationWrapper({super.key, required this.child});
  final Widget child;

  @override
  State<AdminNotificationWrapper> createState() => _AdminNotificationWrapperState();
}

class _AdminNotificationWrapperState extends State<AdminNotificationWrapper> with WidgetsBindingObserver {
  Timer? _timer;
  int _lastNotifiedCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPending();
      _timer = Timer.periodic(const Duration(minutes: 2), (_) => _checkPending());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPending();
    }
  }

  Future<void> _checkPending() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.user?.isAdmin != true) return;
    try {
      final adminService = context.read<AdminService>();
      final count = await adminService.getPendingCount();
      if (!mounted) return;
      if (count > 0 && count > _lastNotifiedCount) {
        _lastNotifiedCount = count;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count == 1
                  ? '1 annonce en attente d\'approbation'
                  : '$count annonces en attente d\'approbation',
            ),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Voir',
              onPressed: () {
                if (context.mounted) context.go('/admin');
              },
            ),
          ),
        );
      }
    } catch (_) {
      // Ignorer les erreurs (réseau, non connecté, etc.)
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

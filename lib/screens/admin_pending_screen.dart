import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../services/admin_service.dart';
import 'app_drawer.dart';

class AdminPendingScreen extends StatefulWidget {
  const AdminPendingScreen({super.key});

  @override
  State<AdminPendingScreen> createState() => _AdminPendingScreenState();
}

class _AdminPendingScreenState extends State<AdminPendingScreen> {
  List<Annonce> _all = [];
  List<Annonce> get _pending =>
      _all.where((a) => a.status.toUpperCase() == 'PENDING').toList();
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(0));
  }

  Future<void> _load(int page) async {
    if (_loading) return;
    final service = context.read<AdminService>();
    setState(() => _loading = true);
    try {
      final result = await service.getAnnonces(page: page, size: 50);
      if (!mounted) return;
      setState(() {
        if (page == 0) {
          _all = result.content;
        } else {
          _all = [..._all, ...result.content];
        }
        _page = page;
        _hasMore = !result.last;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Future<void> _approve(Annonce a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approuver l\'annonce'),
        content: const Text('Approuver cette annonce ? Elle sera visible par les acheteurs.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Approuver')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final service = context.read<AdminService>();
    try {
      await service.approveAnnonce(a.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Annonce approuvée')),
      );
      _load(0);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Future<void> _reject(Annonce a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejeter l\'annonce'),
        content: const Text('Rejeter cette annonce ? Le vendeur en sera informé.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: Colors.red), child: const Text('Rejeter')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final service = context.read<AdminService>();
    try {
      await service.rejectAnnonce(a.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Annonce refusée')),
      );
      _load(0);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pending;

    return Scaffold(
      appBar: AppBar(title: const Text('Admin – Valider les annonces')),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () => _load(0),
        child: _loading && _all.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : pending.isEmpty
                ? const Center(
                    child: Text(
                      'Aucune annonce en attente.',
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: pending.length +
                        (_hasMore && _loading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= pending.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final a = pending[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                    leading: imageUrlFor(a.firstImage).isNotEmpty
                        ? Image.network(
                            imageUrlFor(a.firstImage),
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.image),
                                )
                              : const Icon(Icons.image),
                          title: Text(a.title),
                          subtitle: Text(
                            '${a.price.toStringAsFixed(0)} FCFA • ${a.sellerName ?? ""}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.check_circle,
                                    color: Colors.green),
                                onPressed: () => _approve(a),
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () => _reject(a),
                              ),
                            ],
                          ),
                          onTap: () => context.push('/annonce/${a.id}'),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../services/annonce_service.dart';
import 'app_drawer.dart';

class MyAnnoncesScreen extends StatefulWidget {
  const MyAnnoncesScreen({super.key});

  @override
  State<MyAnnoncesScreen> createState() => _MyAnnoncesScreenState();
}

class _MyAnnoncesScreenState extends State<MyAnnoncesScreen> {
  List<Annonce> _list = [];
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
    final service = context.read<AnnonceService>();
    setState(() => _loading = true);
    try {
      final result = await service.getMyAnnonces(page: page, size: 20);
      if (!mounted) return;
      setState(() {
        if (page == 0) {
          _list = result.content;
        } else {
          _list = [..._list, ...result.content];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes annonces')),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () => _load(0),
        child: _list.isEmpty && !_loading
            ? const Center(child: Text('Aucune annonce.'))
            : ListView.builder(
                itemCount: _list.length + (_hasMore && _loading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= _list.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final a = _list[index];
                  return ListTile(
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
                      '${a.price.toStringAsFixed(0)} FCFA • ${a.status}',
                    ),
                    onTap: () => context.push('/annonce/${a.id}'),
                  );
                },
              ),
      ),
    );
  }
}

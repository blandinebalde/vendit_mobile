import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../services/cart_service.dart';
import '../services/annonce_service.dart';
import 'app_drawer.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<Annonce> _items = [];
  bool _loading = true;
  final Set<int> _removing = {};
  final Set<int> _buying = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final cart = context.read<CartService>();
      final list = await cart.getCart();
      if (mounted) setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  Future<void> _remove(int annonceId) async {
    if (_removing.contains(annonceId)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retirer du panier'),
        content: const Text('Retirer cet article du panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _removing.add(annonceId));
    try {
      await context.read<CartService>().removeFromCart(annonceId);
      if (mounted) {
        setState(() {
          _items = _items.where((a) => a.id != annonceId).toList();
          _removing.remove(annonceId);
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Article retiré du panier')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _removing.remove(annonceId));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  Future<void> _confirmPurchase(int annonceId) async {
    if (_buying.contains(annonceId)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer l\'achat'),
        content: const Text('Confirmer l\'achat de cet article ? Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _buying.add(annonceId));
    try {
      await context.read<AnnonceService>().buyAnnonce(annonceId);
      if (mounted) {
        setState(() {
          _items = _items.where((a) => a.id != annonceId).toList();
          _buying.remove(annonceId);
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Achat confirmé')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _buying.remove(annonceId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon panier')),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text('Votre panier est vide.'),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => context.go('/catalogue'),
                        icon: const Icon(Icons.list_alt),
                        label: const Text('Parcourir les annonces'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final a = _items[index];
                      final removing = _removing.contains(a.id);
                      final buying = _buying.contains(a.id);
                      final url = imageUrlFor(a.firstImage).isNotEmpty ? imageUrlFor(a.firstImage) : null;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(8),
                          leading: url != null && url.isNotEmpty
                              ? Image.network(
                                  url,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.image),
                                )
                              : const SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: Icon(Icons.image),
                                ),
                          title: Text(
                            a.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${a.price.toStringAsFixed(0)} FCFA',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal[700],
                                  )),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: removing
                                        ? null
                                        : () => _remove(a.id),
                                    child: removing
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Text('Retirer'),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: buying
                                        ? null
                                        : () => _confirmPurchase(a.id),
                                    child: buying
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text('Confirmer l\'achat'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.open_in_new),
                            onPressed: () => context.push('/annonce/${a.id}'),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

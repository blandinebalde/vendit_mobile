import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../services/annonce_service.dart';
import '../services/cart_service.dart';
import 'app_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Annonce> _annonces = [];
  List<Annonce> _cartItems = [];
  List<Annonce> _myPurchases = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      if (user.role == 'USER') {
        final cart = context.read<CartService>();
        final annonceService = context.read<AnnonceService>();
        final cartList = await cart.getCart();
        final purchases = await annonceService.getMyPurchases();
        if (mounted) setState(() {
          _cartItems = cartList;
          _myPurchases = purchases;
          _loading = false;
        });
      } else {
        final annonceService = context.read<AnnonceService>();
        final result = await annonceService.getMyAnnonces(page: 0, size: 100);
        if (mounted) setState(() {
          _annonces = result.content;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Non connecté'),
              TextButton(
                onPressed: () => context.push('/login'),
                child: const Text('Se connecter'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon tableau de bord')),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: user.role == 'USER' ? _buildClientDashboard(context, user) : _buildVendeurDashboard(context, user),
              ),
            ),
    );
  }

  Widget _buildClientDashboard(BuildContext context, User user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '👋 Bienvenue ${user.firstName ?? ''}!',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (user.code != null && user.code!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Votre code client : ${user.code}', style: Theme.of(context).textTheme.bodyMedium),
          ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => context.go('/catalogue'),
          icon: const Icon(Icons.shopping_bag),
          label: const Text('Parcourir les annonces'),
        ),
        const SizedBox(height: 24),
        Text('🛒 Mon panier', style: Theme.of(context).textTheme.titleLarge),
        Text('${_cartItems.length} article(s) dans le panier', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        if (_cartItems.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Votre panier est vide. Parcourir les annonces pour ajouter des articles.'),
          )
        else
          ..._cartItems.map((a) => _CartItemCard(
                annonce: a,
                onRemove: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Retirer du panier'),
                      content: const Text('Retirer cet article du panier ?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retirer')),
                      ],
                    ),
                  );
                  if (ok == true && mounted) {
                    await context.read<CartService>().removeFromCart(a.id);
                    _load();
                  }
                },
                onConfirm: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Confirmer l\'achat'),
                      content: const Text('Confirmer l\'achat de cet article ? Cette action est définitive.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmer')),
                      ],
                    ),
                  );
                  if (ok == true && mounted) {
                    await context.read<AnnonceService>().buyAnnonce(a.id);
                    _load();
                  }
                },
                onTap: () => context.push('/annonce/${a.id}'),
              )),
        const SizedBox(height: 24),
        Text('📦 Historique d\'achats', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (_myPurchases.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Aucun achat pour le moment.'),
          )
        else
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 0.75,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: _myPurchases.map((a) => _PurchaseCard(annonce: a)).toList(),
          ),
      ],
    );
  }

  Widget _buildVendeurDashboard(BuildContext context, User user) {
    final approved = _annonces.where((a) => a.status.toUpperCase() == 'APPROVED').length;
    final pending = _annonces.where((a) => a.status.toUpperCase() == 'PENDING').length;
    final rejected = _annonces.where((a) => a.status.toUpperCase() == 'REJECTED').length;
    final totalViews = _annonces.fold<int>(0, (s, a) => s + a.viewCount);
    final totalContacts = _annonces.fold<int>(0, (s, a) => s + a.contactCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '📊 Mon Tableau de bord Vendeur',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text('Gérez vos annonces et suivez vos performances', style: Theme.of(context).textTheme.bodyMedium),
        if (user.creditBalance != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Text('Crédits : ${user.creditBalance!.toStringAsFixed(0)} ', style: const TextStyle(fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => context.go('/credits'),
                  child: const Text('Acheter des crédits'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.go('/credits'),
                icon: const Icon(Icons.credit_card),
                label: const Text('Crédits'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => context.go('/vendre'),
                icon: const Icon(Icons.add),
                label: const Text('Publier'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            _StatCard(title: 'Mes annonces', value: '${_annonces.length}', subtitle: '$approved approuvées, $pending en attente'),
            const SizedBox(width: 8),
            _StatCard(title: 'Vues', value: '$totalViews', subtitle: 'Personnes intéressées'),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _StatCard(title: 'Contacts', value: '$totalContacts', subtitle: 'Messages reçus'),
            const SizedBox(width: 8),
            _StatCard(
              title: 'Taux contact',
              value: totalViews > 0 ? '${((totalContacts / totalViews) * 100).toStringAsFixed(1)}%' : '0%',
              subtitle: 'Conversion',
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('📊 État de mes annonces', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Chip(label: Text('Approuvées: $approved'), backgroundColor: Colors.green.shade100),
            const SizedBox(width: 8),
            Chip(label: Text('En attente: $pending'), backgroundColor: Colors.orange.shade100),
            const SizedBox(width: 8),
            Chip(label: Text('Rejetées: $rejected'), backgroundColor: Colors.red.shade100),
          ],
        ),
        const SizedBox(height: 24),
        Text('📋 Mes annonces', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (_annonces.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Aucune annonce. Publiez votre première annonce !'),
          )
        else
          ..._annonces.take(10).map((a) => ListTile(
                leading: imageUrlFor(a.firstImage).isNotEmpty
                    ? Image.network(imageUrlFor(a.firstImage), width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                    : const Icon(Icons.image),
                title: Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${a.price.toStringAsFixed(0)} FCFA · ${a.status}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/annonce/${a.id}'),
              )),
        if (_annonces.length > 10)
          TextButton(
            onPressed: () => context.go('/my-annonces'),
            child: const Text('Voir toutes mes annonces'),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value, required this.subtitle});
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelMedium),
              Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.annonce,
    required this.onRemove,
    required this.onConfirm,
    required this.onTap,
  });
  final Annonce annonce;
  final VoidCallback onRemove;
  final VoidCallback onConfirm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = imageUrlFor(annonce.firstImage).isNotEmpty ? imageUrlFor(annonce.firstImage) : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              if (url != null)
                Image.network(url, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
              else
                const SizedBox(width: 64, height: 64, child: Icon(Icons.image)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(annonce.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text('${annonce.price.toStringAsFixed(0)} FCFA', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700])),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton(onPressed: onRemove, child: const Text('Retirer')),
                        FilledButton(onPressed: onConfirm, child: const Text('Confirmer l\'achat')),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({required this.annonce});
  final Annonce annonce;

  @override
  Widget build(BuildContext context) {
    final url = imageUrlFor(annonce.firstImage).isNotEmpty ? imageUrlFor(annonce.firstImage) : null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/annonce/${annonce.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  url != null
                      ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                      : const Icon(Icons.image),
                  const Positioned(
                    top: 4,
                    right: 4,
                    child: Chip(label: Text('Vendue', style: TextStyle(fontSize: 10)), padding: EdgeInsets.zero),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                annonce.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
              child: Text(
                '${annonce.price.toStringAsFixed(0)} FCFA',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal[700]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../models/category.dart';
import '../services/annonce_service.dart';
import '../providers/auth_provider.dart';
import 'app_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category> _categories = [];
  List<Annonce> _annonces = [];
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;
  String? _search;
  int? _categoryId;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      _loadPage(0);
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        _hasMore &&
        !_loading) {
      _loadPage(_page + 1);
    }
  }

  Future<void> _loadCategories() async {
    debugPrint('[Home] _loadCategories début');
    final service = context.read<AnnonceService>();
    try {
      final list = await service.getCategories();
      debugPrint('[Home] _loadCategories OK: ${list.length} catégories');
      if (mounted) setState(() => _categories = list);
    } catch (e, st) {
      debugPrint('[Home] _loadCategories ERREUR: $e');
      debugPrint('[Home] $st');
    }
  }

  Future<void> _loadPage(int page) async {
    if (_loading) return;
    debugPrint('[Home] _loadPage début page=$page');
    final service = context.read<AnnonceService>();
    setState(() => _loading = true);
    try {
      final result = await service.getPublicAnnonces(
        page: page,
        size: 20,
        search: _search?.isEmpty == true ? null : _search,
        categoryId: _categoryId,
      );
      debugPrint('[Home] _loadPage OK: ${result.content.length} annonces');
      if (!mounted) return;
      setState(() {
        if (page == 0) {
          _annonces = result.content;
        } else {
          _annonces = [..._annonces, ...result.content];
        }
        _page = page;
        _hasMore = !result.last;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('[Home] _loadPage ERREUR: $e');
      debugPrint('[Home] $st');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          'web/icons/logo_vendit.png',
          height: 32,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Text('Vendit'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.go('/catalogue'),
            tooltip: 'Rechercher',
          ),
          if (auth.isAuthenticated) ...[
            IconButton(
              icon: const Icon(Icons.dashboard),
              onPressed: () => context.push('/dashboard'),
              tooltip: 'Mon compte',
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Déconnexion'),
                    content: const Text('Voulez-vous vraiment vous déconnecter ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Annuler'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Déconnexion'),
                      ),
                    ],
                  ),
                ).then((ok) async {
                  if (ok == true && context.mounted) {
                    await auth.logout();
                    if (context.mounted) context.go('/home');
                  }
                });
              },
              tooltip: 'Déconnexion',
            ),
          ] else
            TextButton.icon(
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.login, size: 20),
              label: const Text('Connecter'),
            ),
        ],
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () => _loadPage(0),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Hero (aligné frontend)
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  border: Border(bottom: BorderSide(color: Colors.teal.shade100)),
                ),
                child: Column(
                  children: [
                    Text(
                      'Prêt à faire du tri dans tes placards ?',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.teal.shade900,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Achetez et vendez en toute simplicité sur Vendit.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.teal.shade700),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: () {
                            if (auth.isAuthenticated) {
                              context.go('/vendre');
                            } else {
                              context.push('/register');
                            }
                          },
                          child: const Text('Commencer à vendre'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () => context.go('/catalogue'),
                          child: const Text('Découvrir comment ça marche'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Feed
            if (_annonces.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final a = _annonces[index];
                      return _AnnonceCard(annonce: a);
                    },
                    childCount: _annonces.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: OutlinedButton(
                      onPressed: () => context.go('/catalogue'),
                      child: const Text('Voir plus'),
                    ),
                  ),
                ),
              ),
            ],
            // Catégories les plus prisées
            if (_categories.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catégories les plus prisées',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _categories.map((cat) {
                          return ActionChip(
                            label: Text(cat.name),
                            onPressed: () => context.go('/catalogue?categoryId=${cat.id}'),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            // Comment ça marche
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                color: Colors.grey.shade100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Comment ça marche ?',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _HowStep(num: 1, text: 'Créez votre compte en quelques secondes.'),
                    _HowStep(num: 2, text: 'Publiez ou parcourez les annonces.'),
                    _HowStep(num: 3, text: 'Contactez et finalisez en toute simplicité.'),
                    const SizedBox(height: 20),
                    Center(
                      child: auth.isAuthenticated
                          ? FilledButton(
                              onPressed: () => context.go('/vendre'),
                              child: const Text('Vendre des articles'),
                            )
                          : FilledButton(
                              onPressed: () => context.push('/register'),
                              child: const Text('S\'inscrire gratuitement'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: auth.isAuthenticated && auth.user?.isVendeur == true
          ? FloatingActionButton.extended(
              onPressed: () => context.go('/vendre'),
              icon: const Icon(Icons.add),
              label: const Text('Vendre'),
            )
          : null,
    );
  }
}

class _HowStep extends StatelessWidget {
  const _HowStep({required this.num, required this.text});
  final int num;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.teal,
            child: Text('$num', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _AnnonceCard extends StatelessWidget {
  const _AnnonceCard({required this.annonce});
  final Annonce annonce;

  @override
  Widget build(BuildContext context) {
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
                  imageUrlFor(annonce.firstImage).isNotEmpty
                      ? Image.network(
                          imageUrlFor(annonce.firstImage),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.image_not_supported,
                            size: 48,
                          ),
                        )
                      : const Icon(Icons.image, size: 48),
                  if (annonce.toutDoitPartir)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Tout doit partir',
                            style: TextStyle(color: Colors.white, fontSize: 10)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    annonce.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '${annonce.price.toStringAsFixed(0)} FCFA',
                    style: TextStyle(
                      color: Colors.teal[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

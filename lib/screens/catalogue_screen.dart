import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../models/category.dart';
import '../services/annonce_service.dart';
import 'app_drawer.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key, this.search, this.categoryId});

  final String? search;
  final int? categoryId;

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  List<Category> _categories = [];
  List<Annonce> _annonces = [];
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;
  String? _search;
  int? _categoryId;
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search = widget.search;
    _categoryId = widget.categoryId;
    if (_search != null) _searchController.text = _search!;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      _loadPage(0);
    });
  }

  @override
  void didUpdateWidget(covariant CatalogueScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.search != _search || widget.categoryId != _categoryId) {
      setState(() {
        _search = widget.search;
        _categoryId = widget.categoryId;
        if (widget.search != null) _searchController.text = widget.search!;
        _hasMore = true;
      });
      _loadPage(0);
    }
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
    final service = context.read<AnnonceService>();
    try {
      final list = await service.getCategories();
      if (mounted) setState(() => _categories = list);
    } catch (_) {}
  }

  Future<void> _loadPage(int page) async {
    if (_loading) return;
    final service = context.read<AnnonceService>();
    setState(() => _loading = true);
    try {
      final result = await service.getPublicAnnonces(
        page: page,
        size: 20,
        search: _search?.isEmpty == true ? null : _search,
        categoryId: _categoryId,
      );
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
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Annonces'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              final q = _searchController.text.trim();
              setState(() {
                _search = q.isEmpty ? null : q;
                _hasMore = true;
              });
              _loadPage(0);
            },
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onSubmitted: (v) {
                setState(() {
                  _search = v.isEmpty ? null : v;
                  _hasMore = true;
                });
                _loadPage(0);
              },
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length + 1,
                itemBuilder: (context, i) {
                  final isAll = i == 0;
                  final cat = isAll ? null : _categories[i - 1];
                  final selected = isAll ? _categoryId == null : _categoryId == cat?.id;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(isAll ? 'Tout' : cat!.name),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _categoryId = isAll ? null : cat?.id;
                          _hasMore = true;
                        });
                        _loadPage(0);
                      },
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadPage(0),
              child: GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _annonces.length + (_loading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= _annonces.length) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final a = _annonces[index];
                  return _AnnonceCard(annonce: a);
                },
              ),
            ),
          ),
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
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image_not_supported, size: 48),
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

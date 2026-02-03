import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../models/annonce.dart';
import '../providers/auth_provider.dart';
import '../services/admin_service.dart';
import '../services/annonce_service.dart';
import '../services/cart_service.dart';

class AnnonceDetailScreen extends StatefulWidget {
  const AnnonceDetailScreen({super.key, required this.annonceId});
  final int annonceId;

  @override
  State<AnnonceDetailScreen> createState() => _AnnonceDetailScreenState();
}

class _AnnonceDetailScreenState extends State<AnnonceDetailScreen> {
  Annonce? _annonce;
  bool _loading = true;
  String? _error;
  int? _loadedId;
  bool _inCart = false;
  bool _addedToCart = false;
  bool _addingToCart = false;
  int _selectedImageIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = widget.annonceId;
    if (id <= 0) {
      if (_error == null) {
        setState(() {
          _error = 'ID invalide';
          _loading = false;
        });
      }
      return;
    }
    if (_loadedId == id) return;
    _loadedId = id;
    setState(() {
      _annonce = null;
      _error = null;
      _loading = true;
      _inCart = false;
      _addedToCart = false;
    });
    _load();
  }

  Future<void> _load() async {
    final id = widget.annonceId;
    if (id <= 0) return;
    final annonceService = context.read<AnnonceService>();
    try {
      Annonce a = await annonceService.getPublicAnnonce(id);
      if (!mounted) return;
      setState(() {
        _annonce = a;
        _loading = false;
        _selectedImageIndex = 0;
      });
      _loadCartIfCanAdd(a);
    } catch (e) {
      if (!mounted) return;
      // Pour les annonces en attente (PENDING), l'API publique renvoie une erreur.
      // Si l'utilisateur est admin, réessayer avec l'endpoint admin.
      final auth = context.read<AuthProvider>();
      if (auth.user?.isAdmin == true) {
        try {
          final adminService = context.read<AdminService>();
          final a = await adminService.getAnnonceById(id);
          if (!mounted) return;
          setState(() {
            _annonce = a;
            _loading = false;
            _error = null;
            _selectedImageIndex = 0;
          });
          _loadCartIfCanAdd(a);
        } catch (e2) {
          if (!mounted) return;
          setState(() {
            _error = e2.toString().replaceFirst('ApiException: ', '');
            _loading = false;
          });
        }
      } else {
        setState(() {
          _error = e.toString().replaceFirst('ApiException: ', '');
          _loading = false;
        });
      }
    }
  }

  bool _canAddToCart(Annonce a) {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated || auth.user == null) return false;
    if (a.sellerId != null && auth.user!.id == a.sellerId) return false;
    if (a.status.toUpperCase() == 'SOLD') return false;
    return true;
  }

  Future<void> _loadCartIfCanAdd(Annonce a) async {
    if (!_canAddToCart(a)) return;
    try {
      final cart = context.read<CartService>();
      final items = await cart.getCart();
      if (mounted) setState(() => _inCart = items.any((x) => x.id == a.id));
    } catch (_) {}
  }

  Future<void> _addToCart() async {
    final a = _annonce;
    if (a == null || _addingToCart || !_canAddToCart(a)) return;
    setState(() => _addingToCart = true);
    try {
      await context.read<CartService>().addToCart(a.id);
      if (mounted) {
        setState(() {
          _inCart = true;
          _addedToCart = true;
          _addingToCart = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ajouté au panier')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _addingToCart = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    }
  }

  static String _conditionLabel(String? condition) {
    if (condition == null) return '';
    const labels = {
      'NEUF': 'Neuf',
      'OCCASION': 'Occasion',
      'TRES_BON_ETAT': 'Très bon état',
      'BON_ETAT': 'Bon état',
    };
    return labels[condition.toUpperCase()] ?? condition;
  }

  /// Numéro à utiliser pour WhatsApp (sellerWhatsapp en priorité, sinon sellerPhone).
  String _whatsAppPhone(Annonce a) {
    final raw = (a.sellerWhatsapp ?? a.sellerPhone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    return raw.replaceAll(RegExp(r'^\+'), '');
  }

  String _whatsAppLink(String phone, String title) {
    final msg = Uri.encodeComponent('Bonjour, je suis intéressé(e) par: $title');
    return 'https://wa.me/$phone?text=$msg';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Détail')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _annonce == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        ),
        body: Center(child: Text(_error ?? 'Annonce introuvable')),
      );
    }
    final a = _annonce!;
    final canAdd = _canAddToCart(a);
    final showInCart = canAdd && (_inCart || _addedToCart);
    final images = a.images ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(a.title, overflow: TextOverflow.ellipsis),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (images.isNotEmpty)
              SizedBox(
                height: 280,
                child: PageView.builder(
                  itemCount: images.length,
                  onPageChanged: (i) => setState(() => _selectedImageIndex = i),
                  itemBuilder: (context, i) => Image.network(
                    imageUrlFor(images[i]),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 64),
                  ),
                ),
              )
            else
              const SizedBox(height: 200, child: Center(child: Icon(Icons.image, size: 64))),
            if (images.length > 1)
              SizedBox(
                height: 56,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  itemBuilder: (context, i) {
                    final isSelected = i == _selectedImageIndex;
                    return Padding(
                      padding: const EdgeInsets.all(4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedImageIndex = i),
                        child: Container(
                          width: 56,
                          decoration: BoxDecoration(
                            border: Border.all(color: isSelected ? Colors.teal : Colors.grey, width: 2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Image.network(
                            imageUrlFor(images[i]),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.image),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (a.size != null || a.condition != null || a.brand != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [if (a.size != null) a.size, if (a.condition != null) _conditionLabel(a.condition), if (a.brand != null) a.brand]
                            .join(' · '),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (a.toutDoitPartir && a.originalPrice != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${a.originalPrice!.toStringAsFixed(0)} FCFA',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                ),
                          ),
                        ),
                      Text(
                        '${a.price.toStringAsFixed(0)} FCFA',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (a.brand != null) _AttrRow(label: 'Marque', value: a.brand!),
                  if (a.size != null) _AttrRow(label: 'Taille', value: a.size!),
                  if (a.condition != null) _AttrRow(label: 'État', value: _conditionLabel(a.condition)),
                  const SizedBox(height: 16),
                  Text('Description', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(a.description ?? 'Aucune description.', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      if (canAdd && !showInCart)
                        Expanded(
                          child: FilledButton(
                            onPressed: _addingToCart ? null : _addToCart,
                            child: _addingToCart
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Acheter'),
                          ),
                        ),
                      if (canAdd && !showInCart) const SizedBox(width: 8),
                      if (showInCart)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: null,
                            icon: const Icon(Icons.shopping_cart),
                            label: const Text('Dans le panier'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.chat),
                        label: const Text('Message'),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Messagerie bientôt disponible sur l\'app')),
                          );
                        },
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.message),
                        label: const Text('WhatsApp'),
                        onPressed: () async {
                          final phone = _whatsAppPhone(a);
                          if (phone.isEmpty) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Aucun numéro WhatsApp pour ce vendeur')),
                              );
                            }
                            return;
                          }
                          final url = Uri.parse(_whatsAppLink(phone, a.title));
                          try {
                            await launchUrl(url, mode: LaunchMode.externalApplication);
                          } catch (_) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Impossible d\'ouvrir WhatsApp. Vérifiez que l\'app est installée.')),
                              );
                            }
                          }
                        },
                      ),
                      if (a.sellerPhone != null && a.sellerPhone!.isNotEmpty)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.phone),
                          label: const Text('Appeler'),
                          onPressed: () async {
                            final url = Uri.parse('tel:${a.sellerPhone}');
                            try {
                              await launchUrl(url);
                            } catch (_) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Impossible d\'ouvrir le téléphone')),
                                );
                              }
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (a.sellerName != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.sellerName!, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('Vendeur sur la plateforme', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          ],
                        ),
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

class _AttrRow extends StatelessWidget {
  const _AttrRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 80, child: Text(label, style: TextStyle(color: Colors.grey.shade600))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

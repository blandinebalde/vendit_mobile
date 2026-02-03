import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../models/category.dart';
import '../models/tarif.dart';
import '../providers/auth_provider.dart';
import '../services/annonce_service.dart';
import '../services/tarif_service.dart';
import 'app_drawer.dart';

const int _maxTitle = 200;
const int _maxDesc = 2000;
const int _maxPhotos = 5;
const int _maxFileSizeMb = 5;

class CreateAnnonceScreen extends StatefulWidget {
  const CreateAnnonceScreen({super.key});

  @override
  State<CreateAnnonceScreen> createState() => _CreateAnnonceScreenState();
}

class _CreateAnnonceScreenState extends State<CreateAnnonceScreen> {
  int _currentStep = 1;
  bool _initialLoading = true;
  bool _loading = false;
  String _loadingPhase = '';
  String? _error;

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _brandController = TextEditingController();
  final _colorController = TextEditingController();
  final _locationController = TextEditingController();

  List<Category> _categories = [];
  List<Tarif> _tarifs = [];
  int? _categoryId;
  String? _publicationType;
  String? _condition;
  String? _size;
  bool _toutDoitPartir = false;
  final _originalPriceController = TextEditingController();
  bool _isLot = false;
  bool _acceptPaymentOnDelivery = false;
  bool _optionsExpanded = false;

  List<XFile> _photoFiles = [];
  final ImagePicker _picker = ImagePicker();
  String? _fileRejectMessage;

  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _brandController.dispose();
    _colorController.dispose();
    _locationController.dispose();
    _originalPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() => _initialLoading = true);
    try {
      final cat = context.read<AnnonceService>().getCategories();
      final tar = context.read<TarifService>().getTarifs();
      final categories = await cat;
      final tarifs = await tar;
      if (mounted) {
        setState(() {
          _categories = categories;
          _tarifs = tarifs.where((t) => t.active).toList();
          if (_categories.isNotEmpty && _categoryId == null) {
            _categoryId = _categories.first.id;
          }
          if (_tarifs.isNotEmpty && _publicationType == null) {
            _publicationType = _tarifs.first.typeName;
          }
          _initialLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Impossible de charger les données. Réessayez.';
          _initialLoading = false;
        });
      }
    }
  }

  Tarif? get _selectedTarif =>
      _tarifs.cast<Tarif?>().firstWhere(
            (t) => t?.typeName == _publicationType,
            orElse: () => null,
          );

  int get _creditCost => _selectedTarif != null ? _selectedTarif!.price.toInt() : 0;

  double get _creditBalance => context.read<AuthProvider>().user?.creditBalance ?? 0;

  bool get _hasEnoughCredits => _creditBalance >= _creditCost;

  bool _validateStep1() {
    _errors = {};
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _errors['title'] = 'Le titre est obligatoire.';
    } else if (title.length > _maxTitle) {
      _errors['title'] = 'Le titre ne doit pas dépasser $_maxTitle caractères.';
    }
    final price = double.tryParse(_priceController.text.replaceAll(',', '.'));
    if (price == null || price < 1) {
      _errors['price'] = 'Le prix doit être supérieur à 0.';
    }
    if (_descriptionController.text.length > _maxDesc) {
      _errors['description'] = 'La description ne doit pas dépasser $_maxDesc caractères.';
    }
    if (_categoryId == null) {
      _errors['categoryId'] = 'Veuillez choisir une catégorie.';
    }
    if (_publicationType == null || _publicationType!.isEmpty) {
      _errors['publicationType'] = 'Veuillez choisir un type de publication.';
    }
    setState(() {});
    return _errors.isEmpty;
  }

  bool _validateStep2() {
    _errors = {};
    if (_photoFiles.isEmpty) {
      _errors['photos'] = 'Ajoutez au moins une photo.';
    }
    setState(() {});
    return _errors.isEmpty;
  }

  void _nextStep() {
    if (_currentStep == 1 && !_validateStep1()) return;
    if (_currentStep == 2 && !_validateStep2()) return;
    if (_currentStep < 3) setState(() => _currentStep++);
  }

  void _prevStep() {
    if (_currentStep > 1) setState(() => _currentStep--);
  }

  Future<void> _pickImages() async {
    if (_photoFiles.length >= _maxPhotos) {
      setState(() => _fileRejectMessage = 'Maximum $_maxPhotos photos.');
      return;
    }
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 85,
        limit: _maxPhotos - _photoFiles.length,
      );
      if (!mounted) return;
      _fileRejectMessage = null;
      final maxBytes = _maxFileSizeMb * 1024 * 1024;
      for (final x in images) {
        if (_photoFiles.length >= _maxPhotos) break;
        final bytes = await x.length();
        if (bytes > maxBytes) {
          _fileRejectMessage = '${x.name} : max $_maxFileSizeMb Mo par fichier.';
          continue;
        }
        _photoFiles.add(x);
      }
      setState(() {});
    } catch (e) {
      if (mounted) setState(() => _fileRejectMessage = e.toString());
    }
  }

  void _removePhoto(int index) {
    setState(() => _photoFiles.removeAt(index));
    _fileRejectMessage = null;
  }

  Future<void> _submit() async {
    _error = null;
    if (!_validateStep1() || !_validateStep2()) {
      setState(() => _error = 'Veuillez corriger les champs signalés.');
      return;
    }
    if (!_hasEnoughCredits) {
      setState(() => _error =
          'Solde insuffisant : il vous faut $_creditCost crédits (votre solde : ${_creditBalance.toInt()} crédits).');
      return;
    }
    setState(() {
      _loading = true;
      _loadingPhase = 'Création de l\'annonce...';
    });
    try {
      final body = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        'price': double.parse(_priceController.text.replaceAll(',', '.')),
        'categoryId': _categoryId,
        'publicationType': _publicationType,
        'images': <String>[],
      };
      if (_condition != null && _condition!.isNotEmpty) body['condition'] = _condition;
      if (_size != null && _size!.isNotEmpty) body['size'] = _size;
      if (_brandController.text.trim().isNotEmpty) body['brand'] = _brandController.text.trim();
      if (_colorController.text.trim().isNotEmpty) body['color'] = _colorController.text.trim();
      if (_locationController.text.trim().isNotEmpty) body['location'] = _locationController.text.trim();
      body['toutDoitPartir'] = _toutDoitPartir;
      if (_toutDoitPartir) {
        final op = double.tryParse(_originalPriceController.text.replaceAll(',', '.'));
        if (op != null && op > 0) body['originalPrice'] = op;
      }
      body['isLot'] = _isLot;
      body['acceptPaymentOnDelivery'] = _acceptPaymentOnDelivery;

      final annonceService = context.read<AnnonceService>();
      final created = await annonceService.createAnnonce(body);
      if (!mounted) return;

      if (_photoFiles.isNotEmpty) {
        setState(() => _loadingPhase = 'Envoi des photos...');
        try {
          await annonceService.uploadPhotos(created.id, _photoFiles);
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = 'Les photos n\'ont pas pu être envoyées. Vérifiez votre connexion et réessayez. Détail: $e';
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(created.code.isNotEmpty
              ? 'Annonce créée. Réf. ${created.code}. Elle sera publiée après modération.'
              : 'Annonce créée. Elle sera publiée après modération.'),
        ),
      );
      context.go('/dashboard');
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  void _cancel() => context.go('/dashboard');

  String _getCategoryName(int? id) {
    if (id == null) return '—';
    final c = _categories.cast<Category?>().firstWhere(
          (x) => x?.id == id,
          orElse: () => null,
        );
    return c?.name ?? '—';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Publier une annonce')),
      drawer: const AppDrawer(),
      body: _initialLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Chargement du formulaire...'),
                ],
              ),
            )
          : _loading
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_loadingPhase),
                      const SizedBox(height: 8),
                      Text('Veuillez ne pas fermer.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Remplissez les étapes. Les champs marqués * sont obligatoires.',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 12),
                      _buildStepper(),
                      const SizedBox(height: 16),
                      if (_currentStep == 1) _buildStep1(),
                      if (_currentStep == 2) _buildStep2(),
                      if (_currentStep == 3) _buildStep3(),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.warning_amber, color: Colors.red.shade700),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_error!, style: TextStyle(color: Colors.red.shade900))),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          if (_currentStep > 1)
                            OutlinedButton(
                              onPressed: _prevStep,
                              child: const Text('← Retour'),
                            ),
                          if (_currentStep > 1) const SizedBox(width: 8),
                          if (_currentStep < 3)
                            FilledButton(
                              onPressed: _nextStep,
                              child: const Text('Suivant →'),
                            ),
                          if (_currentStep == 3) ...[
                            FilledButton(
                              onPressed: _hasEnoughCredits ? _submit : null,
                              child: const Text('Publier l\'annonce'),
                            ),
                            if (!_hasEnoughCredits)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text('Crédits insuffisants', style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
                              ),
                          ],
                          const Spacer(),
                          TextButton(onPressed: _cancel, child: const Text('Annuler')),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStepper() {
    return Row(
      children: [
        _stepCircle(1, 'Infos'),
        Expanded(child: Container(height: 2, color: _currentStep > 1 ? Colors.teal : Colors.grey.shade300)),
        _stepCircle(2, 'Photos'),
        Expanded(child: Container(height: 2, color: _currentStep > 2 ? Colors.teal : Colors.grey.shade300)),
        _stepCircle(3, 'Récap'),
      ],
    );
  }

  Widget _stepCircle(int step, String label) {
    final active = _currentStep >= step;
    final done = _currentStep > step;
    return Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: done ? Colors.teal : (active ? Colors.teal : Colors.grey.shade300),
          child: Text('$step', style: TextStyle(color: active || done ? Colors.white : Colors.grey.shade600, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11, color: active ? Colors.teal : Colors.grey)),
      ],
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Informations de l\'annonce', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(
          controller: _titleController,
          decoration: InputDecoration(
            labelText: 'Titre *',
            errorText: _errors['title'],
            counterText: '${_titleController.text.length}/$_maxTitle',
          ),
          maxLength: _maxTitle,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Prix (FCFA) *',
            errorText: _errors['price'],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          maxLength: _maxDesc,
          decoration: InputDecoration(
            labelText: 'Description',
            errorText: _errors['description'],
            counterText: '${_descriptionController.text.length}/$_maxDesc',
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          value: _categoryId,
          decoration: InputDecoration(labelText: 'Catégorie *', errorText: _errors['categoryId']),
          items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text('${c.icon ?? ''} ${c.name}'.trim()))).toList(),
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _condition,
          decoration: const InputDecoration(labelText: 'État'),
          items: const [
            DropdownMenuItem(value: null, child: Text('—')),
            DropdownMenuItem(value: 'NEUF', child: Text('Neuf')),
            DropdownMenuItem(value: 'OCCASION', child: Text('Occasion')),
            DropdownMenuItem(value: 'TRES_BON_ETAT', child: Text('Très bon état')),
            DropdownMenuItem(value: 'BON_ETAT', child: Text('Bon état')),
          ],
          onChanged: (v) => setState(() => _condition = v),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _publicationType,
          decoration: InputDecoration(labelText: 'Type de publication *', errorText: _errors['publicationType']),
          items: _tarifs.map((t) {
            final days = t.durationDays != null && t.durationDays! > 0 ? '${t.durationDays} j' : 'Illimité';
            return DropdownMenuItem(
              value: t.typeName,
              child: Text('${t.typeName} — ${t.price.toInt()} crédits ($days)'),
            );
          }).toList(),
          onChanged: (v) => setState(() => _publicationType = v),
        ),
        const SizedBox(height: 4),
        Text(
          'Coût : $_creditCost crédits — Votre solde : ${_creditBalance.toInt()} crédits',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
        if (!_hasEnoughCredits)
          TextButton(
            onPressed: () => context.push('/credits'),
            child: const Text('Acheter des crédits'),
          ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => setState(() => _optionsExpanded = !_optionsExpanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(_optionsExpanded ? Icons.expand_more : Icons.chevron_right),
                const Text('Options (taille, marque, localisation…)'),
              ],
            ),
          ),
        ),
        if (_optionsExpanded) ...[
          DropdownButtonFormField<String>(
            value: _size,
            decoration: const InputDecoration(labelText: 'Taille'),
            items: const [
              DropdownMenuItem(value: null, child: Text('—')),
              DropdownMenuItem(value: 'XS', child: Text('XS')),
              DropdownMenuItem(value: 'S', child: Text('S')),
              DropdownMenuItem(value: 'M', child: Text('M')),
              DropdownMenuItem(value: 'L', child: Text('L')),
              DropdownMenuItem(value: 'XL', child: Text('XL')),
              DropdownMenuItem(value: 'XXL', child: Text('XXL')),
            ],
            onChanged: (v) => setState(() => _size = v),
          ),
          TextField(controller: _brandController, decoration: const InputDecoration(labelText: 'Marque')),
          TextField(controller: _colorController, decoration: const InputDecoration(labelText: 'Couleur')),
          TextField(controller: _locationController, decoration: const InputDecoration(labelText: 'Localisation')),
          CheckboxListTile(
            title: const Text('Tout doit partir'),
            value: _toutDoitPartir,
            onChanged: (v) => setState(() => _toutDoitPartir = v ?? false),
          ),
          if (_toutDoitPartir)
            TextField(
              controller: _originalPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Prix d\'origine (FCFA)'),
            ),
          CheckboxListTile(
            title: const Text('Lot'),
            value: _isLot,
            onChanged: (v) => setState(() => _isLot = v ?? false),
          ),
          CheckboxListTile(
            title: const Text('Paiement à la livraison'),
            value: _acceptPaymentOnDelivery,
            onChanged: (v) => setState(() => _acceptPaymentOnDelivery = v ?? false),
          ),
        ],
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Photos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('Au moins une photo, maximum $_maxPhotos. JPG, PNG, max $_maxFileSizeMb Mo par fichier.', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
        const SizedBox(height: 12),
        InkWell(
          onTap: _photoFiles.length < _maxPhotos ? _pickImages : null,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey.shade600),
                const SizedBox(height: 8),
                Text(
                  _photoFiles.isEmpty ? 'Appuyez pour ajouter des photos (max $_maxPhotos)' : '${_photoFiles.length}/$_maxPhotos photo(s)',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        if (_errors['photos'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_errors['photos']!, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        if (_fileRejectMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_fileRejectMessage!, style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
          ),
        if (_photoFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _photoFiles.length,
              itemBuilder: (context, i) {
                final x = _photoFiles[i];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 100,
                          height: 100,
                          child: FutureBuilder<Uint8List?>(
                            future: x.readAsBytes(),
                            builder: (context, snap) {
                              if (!snap.hasData || snap.data == null) return const Icon(Icons.image);
                              return Image.memory(snap.data!, fit: BoxFit.cover);
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 20),
                          style: IconButton.styleFrom(backgroundColor: Colors.black54),
                          onPressed: () => _removePhoto(i),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStep3() {
    final priceStr = _priceController.text.trim();
    final price = double.tryParse(priceStr.replaceAll(',', '.'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Récapitulatif', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _recapRow('Titre', _titleController.text.trim().isEmpty ? '—' : _titleController.text.trim()),
        _recapRow('Prix', price != null ? '${price.toStringAsFixed(0)} FCFA' : '—'),
        _recapRow('Catégorie', _getCategoryName(_categoryId)),
        _recapRow('Publication', '$_publicationType ($_creditCost crédits)'),
        if (_descriptionController.text.trim().isNotEmpty)
          _recapRow('Description', _descriptionController.text.trim()),
        _recapRow('Photos', '${_photoFiles.length}/$_maxPhotos photo(s)'),
        if (!_hasEnoughCredits)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Solde insuffisant : $_creditCost crédits requis, vous avez ${_creditBalance.toInt()} crédits.',
              style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
            ),
          ),
      ],
    );
  }

  Widget _recapRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: TextStyle(color: Colors.grey.shade600))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../models/credit_config.dart';
import '../models/credit_transaction.dart';
import '../providers/auth_provider.dart';
import '../services/credit_service.dart';
import 'app_drawer.dart';

/// Méthodes de paiement supportées (aligné backend).
const List<Map<String, String>> _paymentMethods = [
  {'value': 'CARD', 'label': 'Carte', 'icon': '💳'},
  {'value': 'STRIPE', 'label': 'Stripe', 'icon': '🏦'},
  {'value': 'WAVE', 'label': 'Wave', 'icon': '📱'},
  {'value': 'ORANGE_MONEY', 'label': 'Orange Money', 'icon': '🟠'},
];

class BuyCreditsScreen extends StatefulWidget {
  const BuyCreditsScreen({super.key});

  @override
  State<BuyCreditsScreen> createState() => _BuyCreditsScreenState();
}

class _BuyCreditsScreenState extends State<BuyCreditsScreen> {
  CreditConfig? _config;
  double _balance = 0;
  List<CreditTransaction> _transactions = [];
  bool _initialLoading = true;
  bool _loading = false;
  String? _error;

  int _credits = 10;
  String _paymentMethod = 'CARD';
  final _creditsController = TextEditingController(text: '10');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _creditsController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _initialLoading = true);
    try {
      final creditService = context.read<CreditService>();
      final config = await creditService.getConfig();
      final balance = await creditService.getBalance();
      final transactions = await creditService.getTransactions();
      if (mounted) {
        setState(() {
          _config = config;
          _balance = balance;
          _transactions = transactions;
          _initialLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('ApiException: ', '');
          _initialLoading = false;
        });
      }
    }
  }

  double get _amountFcfa {
    if (_config == null || _credits < 1) return 0;
    return _credits * _config!.pricePerCreditFcfa;
  }

  Future<void> _buyCredits() async {
    final amount = int.tryParse(_creditsController.text) ?? _credits;
    if (amount < 1) {
      setState(() => _error = 'Choisissez au moins 1 crédit.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final creditService = context.read<CreditService>();
      final res = await creditService.purchaseCredits(
        credits: amount,
        paymentMethod: _paymentMethod,
      );
      if (!mounted) return;
      // Confirmation immédiate (comme le frontend : pas de paiement réel intégré pour l'instant)
      await creditService.confirmPurchase(res.transactionId);
      if (!mounted) return;
      final newBalance = await creditService.getBalance();
      if (mounted) {
        context.read<AuthProvider>().refreshCreditBalance(newBalance);
        setState(() {
          _balance = newBalance;
          _loading = false;
          _transactions = [];
        });
        await _load();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.creditsAdded.toInt()} crédit${res.creditsAdded.toInt() > 1 ? 's' : ''} ajouté${res.creditsAdded.toInt() > 1 ? 's' : ''} à votre compte.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('ApiException: ', '');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acheter des crédits')),
      drawer: const AppDrawer(),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Les crédits permettent de publier des annonces. Chaque type de publication a un coût en crédits.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  if (_config != null) _buildBalanceCard(),
                  const SizedBox(height: 20),
                  _buildForm(),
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
                  const Text('Historique des achats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_transactions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Aucun achat de crédits pour le moment.'),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _transactions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final tx = _transactions[i];
                        return ListTile(
                          title: Text('${tx.creditsAdded.toInt()} crédits · ${tx.amountFcfa.toStringAsFixed(0)} FCFA'),
                          subtitle: Text('${tx.paymentMethod} · ${tx.status} · ${tx.createdAt ?? ""}'),
                          trailing: _statusChip(tx.status),
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildBalanceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Text('💳', style: TextStyle(fontSize: 40)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Votre solde', style: TextStyle(color: Colors.grey)),
                  Text('${_balance.toStringAsFixed(0)} crédits', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text('1 crédit = ${_config!.pricePerCreditFcfa.toStringAsFixed(0)} FCFA', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Choisir le montant', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Nombre de crédits', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _creditsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      suffixText: 'crédits',
                    ),
                    onChanged: (v) {
                      setState(() {
                        _credits = int.tryParse(v) ?? 0;
                        if (_credits < 0) _credits = 0;
                      });
                    },
                  ),
                ),
              ],
            ),
            if (_config != null && _credits >= 1) ...[
              const SizedBox(height: 8),
              Text('Total : ${_amountFcfa.toStringAsFixed(0)} FCFA', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 20),
            const Text('Méthode de paiement', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _paymentMethods.map((m) {
                final selected = _paymentMethod == m['value'];
                return ChoiceChip(
                  label: Text('${m['icon']} ${m['label']}'),
                  selected: selected,
                  onSelected: (v) => setState(() => _paymentMethod = m['value']!),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(
              'Le paiement en ligne sera intégré prochainement. L\'achat est enregistré et les crédits sont crédités directement.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                TextButton(
                  onPressed: _loading ? null : () => context.go('/dashboard'),
                  child: const Text('Annuler'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: (_loading || _credits < 1) ? null : _buyCredits,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Acheter ${int.tryParse(_creditsController.text) ?? _credits} crédit(s) · ${_amountFcfa.toStringAsFixed(0)} FCFA'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    Color color = Colors.grey;
    if (status.toUpperCase() == 'PAID' || status.toUpperCase() == 'COMPLETED') color = Colors.green;
    if (status.toUpperCase() == 'PENDING') color = Colors.orange;
    if (status.toUpperCase() == 'FAILED') color = Colors.red;
    return Chip(
      label: Text(status, style: const TextStyle(fontSize: 11)),
      backgroundColor: color.withValues(alpha: 0.2),
    );
  }
}

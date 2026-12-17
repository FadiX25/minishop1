import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../data/customer_api_client.dart';
import '../models/order_status.dart';

class OrderStatusScreen extends StatefulWidget {
  const OrderStatusScreen({super.key});

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  List<OrderStatus> _orders = [];
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _orders = [];
    });
    final client = CustomerApiClient(endpoint: AppConfig.customerApiUrl);
    try {
      final orders = await client.lookupOrders(contact: _contactController.text);
      if (mounted) setState(() => _orders = orders);
    } on CustomerApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      client.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Suivre ma commande')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Retrouvez vos commandes avec l’adresse e-mail ou le numéro de téléphone utilisé lors de l’achat.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _contactController,
                    decoration: const InputDecoration(
                      labelText: 'E-mail ou téléphone',
                      prefixIcon: Icon(Icons.contact_phone_outlined),
                    ),
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _lookup(),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Saisissez votre e-mail ou votre téléphone.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _lookup,
                      icon: _loading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                      label: Text(_loading ? 'Recherche…' : 'Rechercher'),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
            if (_orders.isNotEmpty) ...[
              const SizedBox(height: 24),
              for (final order in _orders) ...[
                _OrderResult(order: order),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderResult extends StatelessWidget {
  final OrderStatus order;

  const _OrderResult({required this.order});

  String get _statusLabel => switch (order.status.toLowerCase()) {
    'pending' => 'En attente de confirmation',
    'confirmed' => 'Confirmée',
    'processing' => 'En préparation',
    'shipped' => 'Expédiée',
    'delivered' => 'Livrée',
    'cancelled' => 'Annulée',
    _ => order.status,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_shipping_outlined, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(_statusLabel, style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
            ),
            if (order.createdAt.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Date : ${order.createdAt}', style: TextStyle(color: colors.onSurfaceVariant)),
            ],
            const Divider(height: 24),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${item.quantity} × ${item.name}'),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
                Text('${order.total.toStringAsFixed(2)} TND', style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Paiement en espèces à la livraison.', style: TextStyle(color: colors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

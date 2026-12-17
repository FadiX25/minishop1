import 'dart:math';

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../data/customer_api_client.dart';
import '../data/shopping_state.dart';
import '../models/cart_item.dart';
import '../models/cart_pricing.dart';
import '../models/customer_details.dart';
import '../widgets/review_submission_card.dart';

class CustomerDetailsScreen extends StatefulWidget {
  final List<CartItem> items;
  final CustomerApiClient? apiClient;

  const CustomerDetailsScreen({super.key, required this.items, this.apiClient});

  @override
  State<CustomerDetailsScreen> createState() => _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState extends State<CustomerDetailsScreen> {
  final String _requestId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSubmitting = false;
  bool _isSubmitted = false;
  bool _privacyAccepted = false;
  String? _orderId;

  CustomerApiClient get _apiClient =>
      widget.apiClient ?? CustomerApiClient(endpoint: AppConfig.customerApiUrl);

  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final orderId = await _apiClient.saveOrder(
        customer: CustomerDetails(
          email: _emailController.text.trim(),
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          deliveryAddress: _addressController.text.trim(),
          requestId: _requestId,
        ),
        items: widget.items,
      );
      try {
        await cartStore.clear();
      } catch (_) {
        // The order is already saved; do not treat a local cart cleanup failure
        // as a failed order and invite the customer to submit it again.
      }
      if (mounted) {
        setState(() {
          _orderId = orderId;
          _isSubmitted = true;
        });
      }
    } on CustomerApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Ce champ est obligatoire.'
      : null;

  String? _validateEmail(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())
        ? null
        : 'Saisissez une adresse e-mail valide.';
  }

  String? _validatePhone(String? value) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    final text = value!.trim();
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^[+0-9(). -]{7,32}$').hasMatch(text) && digits.length >= 7
        ? null
        : 'Saisissez un numero de telephone valide.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finaliser la commande')),
      body: SafeArea(
        child: _isSubmitted ? _buildConfirmation(context) : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    final pricing = CartPricing.calculate(widget.items);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in widget.items) ...[
              Text(
                '${item.quantity} x ${item.product.title}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
            ],
            _priceRow('Sous-total', pricing.subtotal),
            if (pricing.discount > 0)
              _priceRow('Remise', -pricing.discount, color: Theme.of(context).colorScheme.primary),
            _priceRow('Livraison', pricing.deliveryFee),
            _priceRow('Total à payer', pricing.total, bold: true),
            if (pricing.unitCount == 2)
              const Text('20 % de remise sur le deuxieme article.'),
            if (pricing.unitCount >= 3)
              const Text('20 % de remise sur le total et livraison offerte !'),
            const SizedBox(height: 20),
            const Text(
              'Vos informations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Card(
              child: const ListTile(
                leading: Icon(Icons.payments_outlined),
                title: Text('Paiement à la livraison'),
                subtitle: Text('Payez en espèces à la réception.'),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'E-mail'),
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: _validateEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _firstNameController,
              decoration: const InputDecoration(labelText: 'Prénom'),
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lastNameController,
              decoration: const InputDecoration(labelText: 'Nom'),
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Téléphone'),
              maxLength: 32,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: _validatePhone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Adresse de livraison',
                alignLabelWithHint: true,
              ),
              minLines: 2,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              validator: _required,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _privacyAccepted,
              onChanged: (value) =>
                  setState(() => _privacyAccepted = value ?? false),
              title: const Text(
                'J autorise la boutique a utiliser ces informations pour traiter et suivre cette commande.',
              ),
              subtitle: const Text(
                'Les details seront enregistres dans le tableau de la boutique. Ne saisissez pas de donnees bancaires ici.',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting || !_privacyAccepted ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Envoyer mes informations'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, double amount, {Color? color, bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: color, fontWeight: bold ? FontWeight.w800 : null)),
            Text('${amount.toStringAsFixed(2)} TND', style: TextStyle(color: color, fontWeight: bold ? FontWeight.w800 : null)),
          ],
        ),
      );

  Widget _buildConfirmation(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF168447), size: 56),
          const SizedBox(height: 16),
          const Text('Vos informations ont ete envoyees.', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (_orderId != null) ...[
            const SizedBox(height: 8),
            SelectableText('Order number: $_orderId', textAlign: TextAlign.center),
          ],
          const SizedBox(height: 8),
          const Text(
            'La boutique pourra vous contacter pour finaliser votre commande. Donnez votre avis sur vos articles :',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF71717A)),
          ),
          const SizedBox(height: 16),
          for (final item in widget.items)
            ReviewSubmissionCard(item: item, orderId: _orderId ?? '', email: _emailController.text.trim()),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Termine')),
        ],
      ),
    );
  }
}

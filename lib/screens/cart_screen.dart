import 'package:flutter/material.dart';

import '../data/shopping_state.dart';
import '../models/product.dart';
import '../models/cart_pricing.dart';
import '../widgets/product_image.dart';
import 'customer_details_screen.dart';

class CartScreen extends StatelessWidget {
  final List<Product> catalog;

  const CartScreen({super.key, required this.catalog});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon panier')),
      body: AnimatedBuilder(
        animation: cartStore,
        builder: (context, _) {
          final items = cartStore.itemsFor(catalog);
          if (items.isEmpty) {
            if (cartStore.itemCount == 0) {
              return const Center(child: Text('Votre panier est vide.'));
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sync_problem_rounded, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Les produits du panier ne sont plus dans le catalogue.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: cartStore.clear,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Vider le panier'),
                    ),
                  ],
                ),
              ),
            );
          }
          final pricing = CartPricing.calculate(items);
          final hasUnavailable = items.any((item) => !item.product.inStock);
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 76,
                              height: 76,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: ProductImage(product: item.product),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(item.product.formattedPrice),
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Retirer un article',
                                        onPressed: () => cartStore.setQuantity(
                                          item.product.id,
                                          item.quantity - 1,
                                        ),
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                      ),
                                      Text('${item.quantity}'),
                                      IconButton(
                                        tooltip: 'Ajouter un article',
                                        onPressed: item.quantity < 99
                                            ? () => cartStore.setQuantity(
                                                item.product.id,
                                                item.quantity + 1,
                                              )
                                            : null,
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        tooltip: 'Supprimer le produit',
                                        onPressed: () => cartStore.setQuantity(
                                          item.product.id,
                                          0,
                                        ),
                                        icon: Icon(
                                          Icons.delete_outline,
                                          color: colors.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!item.product.inStock)
                                    Text(
                                      'Produit indisponible',
                                      style: TextStyle(color: colors.error),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _priceRow('Sous-total', pricing.subtotal),
                      if (pricing.discount > 0)
                        _priceRow('Remise', -pricing.discount, color: colors.primary),
                      _priceRow('Livraison', pricing.deliveryFee),
                      _priceRow('Total', pricing.total, bold: true),
                      if (pricing.unitCount == 2)
                        const Text('20 % de remise sur le deuxieme article.'),
                      if (pricing.unitCount >= 3)
                        const Text('20 % de remise sur le total et livraison offerte !'),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: hasUnavailable
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CustomerDetailsScreen(items: items),
                                ),
                              ),
                        child: const Text('Continuer la commande'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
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
}

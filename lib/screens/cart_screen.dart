import 'package:flutter/material.dart';

import '../data/shopping_state.dart';
import '../models/product.dart';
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
            return const Center(child: Text('Votre panier est vide.'));
          }
          final total = items.fold<double>(
            0,
            (sum, item) => sum + item.product.price * item.quantity,
          );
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
                      Text(
                        'Total : ${total.toStringAsFixed(2)} TND',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
}

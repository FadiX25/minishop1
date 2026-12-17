import 'package:flutter/material.dart';

import '../data/shopping_state.dart';
import '../models/product.dart';
import '../widgets/product_tile.dart';
import 'product_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final List<Product> products;

  const FavoritesScreen({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes favoris')),
      body: AnimatedBuilder(
        animation: favoritesStore,
        builder: (context, _) {
          final favorites = products
              .where((product) => favoritesStore.contains(product.id))
              .toList();
          if (favorites.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Les produits que vous ajoutez apparaitront ici.'),
              ),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 600
                  ? 3
                  : 2;
              return GridView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: favorites.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth >= 600 ? 0.78 : 0.68,
                ),
                itemBuilder: (context, index) {
                  final product = favorites[index];
                  return ProductTitle(
                    product: product,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetailScreen(product: product),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

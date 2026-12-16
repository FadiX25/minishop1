import 'package:flutter/material.dart';

import '../models/product.dart';

IconData iconForCategory(String category) {
  switch (category) {
    case 'smartphones':
      return Icons.smartphone;
    case 'laptops':
      return Icons.laptop;
    case 'mobile-accessories':
      return Icons.headphones;
    case 'furniture':
      return Icons.chair;
    case 'home-decoration':
      return Icons.light;
    case 'groceries':
      return Icons.local_grocery_store;
    default:
      return Icons.shopping_bag;
  }
}

class ProductImage extends StatelessWidget {
  final Product product;
  const ProductImage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fallback = Center(
      child: Container(
        width: 74,
        height: 74,
        decoration: BoxDecoration(
          color: cs.surfaceContainer.withValues(alpha: 0.85),
          shape: BoxShape.circle,
        ),
        child: Icon(
          iconForCategory(product.category),
          size: 38,
          color: cs.primary,
        ),
      ),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cs.primaryContainer, cs.surfaceContainer],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: product.thumbnail == null
          ? fallback
          : Image.network(
              product.thumbnail!,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return fallback;
              },
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
  }
}

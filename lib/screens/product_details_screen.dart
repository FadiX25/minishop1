import 'package:flutter/material.dart';

import '../models/product.dart';
import '../widgets/product_image.dart';
import '../widgets/rating_stars.dart';
import '../widgets/favorite_button.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      appBar: AppBar(
        title: const Text(
          'Détail du produit',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF27272A),
            ),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: FavoriteButton()),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          final image = Container(
            height: wide ? 420 : 300,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFEEEEF3)),
            ),
            clipBehavior: Clip.antiAlias,
            child: ProductImage(product: product),
          );

          final details = Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFEEEEF3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: Color(0xFF27272A),
                  ),
                ),
                if (product.brand != null || product.sku != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (product.brand != null) product.brand!,
                      if (product.sku != null) 'SKU ${product.sku}',
                    ].join(' · '),
                    style: const TextStyle(
                      color: Color(0xFF71717A),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        color: Color(0xFF5B5FEF),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    RatingStars(rating: product.rating),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: product.inStock
                        ? const Color(0xFFEAF8EF)
                        : const Color(0xFFFFECEC),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        product.inStock
                            ? Icons.check_circle_rounded
                            : Icons.error_rounded,
                        size: 16,
                        color: product.inStock
                            ? const Color(0xFF168447)
                            : const Color(0xFFB42318),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        product.inStock
                            ? 'En stock (${product.stock})'
                            : 'Rupture de stock',
                        style: TextStyle(
                          color: product.inStock
                              ? const Color(0xFF168447)
                              : const Color(0xFFB42318),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF27272A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  product.description.isEmpty
                      ? 'Aucune description disponible.'
                      : product.description,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.55,
                    color: Color(0xFF71717A),
                  ),
                ),
                if (product.sourceUrl != null) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Source du produit',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF27272A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    product.sourceUrl!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF5B5FEF),
                    ),
                  ),
                ],
              ],
            ),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: image),
                      const SizedBox(width: 20),
                      Expanded(flex: 4, child: details),
                    ],
                  )
                : Column(
                    children: [image, const SizedBox(height: 16), details],
                  ),
          );
        },
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEEEEF3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.shopping_bag_outlined, color: Color(0xFF71717A)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'La fonctionnalité panier n’est pas encore disponible.',
                    style: TextStyle(
                      color: Color(0xFF71717A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

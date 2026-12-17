import 'package:flutter/material.dart';

import '../data/shopping_state.dart';
import '../models/product.dart';
import '../widgets/product_image.dart';
import '../widgets/rating_stars.dart';
import '../widgets/favorite_button.dart';
import '../widgets/theme_mode_button.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(
          'Détail du produit',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: Padding(
          padding: EdgeInsets.all(8),
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: cs.surfaceContainer,
              foregroundColor: cs.onSurface,
            ),
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_rounded),
          ),
        ),
        actions: [
          ThemeModeButton(),
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: FavoriteButton(productId: product.id),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          final image = Container(
            height: wide ? 420 : 300,
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: cs.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: ProductImage(product: product),
          );

          final details = Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  style: TextStyle(
                    fontSize: 26,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: cs.onSurface,
                  ),
                ),
                if (product.brand != null || product.sku != null) ...[
                  SizedBox(height: 8),
                  Text(
                    [
                      if (product.brand != null) product.brand!,
                      if (product.sku != null) 'SKU ${product.sku}',
                    ].join(' · '),
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      product.formattedPrice,
                      style: TextStyle(
                        color: cs.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Spacer(),
                    RatingStars(rating: product.rating, reviewCount: product.reviewCount),
                  ],
                ),
                SizedBox(height: 18),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: product.inStock
                        ? Color(dark ? 0xFF143524 : 0xFFEAF8EF)
                        : cs.errorContainer,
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
                            ? Color(dark ? 0xFF7DDBA3 : 0xFF11703A)
                            : cs.onErrorContainer,
                      ),
                      SizedBox(width: 6),
                      Text(
                        product.inStock
                            ? 'En stock (${product.stock})'
                            : 'Rupture de stock',
                        style: TextStyle(
                          color: product.inStock
                              ? Color(dark ? 0xFF7DDBA3 : 0xFF11703A)
                              : cs.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 22),
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  product.description.isEmpty
                      ? 'Aucune description disponible.'
                      : product.description,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.55,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Text('Avis clients (${product.reviewCount})', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cs.onSurface)),
                const SizedBox(height: 10),
                if (product.reviews.isEmpty)
                  Text('Pas encore d avis. Commandez cet article pour partager votre experience.', style: TextStyle(color: cs.onSurfaceVariant))
                else
                  for (final review in product.reviews) ...[
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [RatingStars(rating: review.rating.toDouble()), const Spacer(), if (review.createdAt != null) Text('${review.createdAt!.day}/${review.createdAt!.month}/${review.createdAt!.year}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12))]),
                            if (review.comment.isNotEmpty) ...[const SizedBox(height: 6), Text(review.comment)],
                          ],
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: image),
                      SizedBox(width: 20),
                      Expanded(flex: 4, child: details),
                    ],
                  )
                : Column(children: [image, SizedBox(height: 16), details]),
          );
        },
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: product.inStock
                  ? () async {
                      await cartStore.add(product);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ajoute au panier.')),
                        );
                      }
                    }
                  : null,
              icon: const Icon(Icons.add_shopping_cart),
              label: Text(
                product.inStock ? 'Ajouter au panier' : 'Rupture de stock',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

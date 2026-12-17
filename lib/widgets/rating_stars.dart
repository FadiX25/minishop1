import 'package:flutter/material.dart';

import '../data/review_state.dart';
import '../models/product.dart';

class RatingStars extends StatelessWidget {
  final double? rating;
  final int reviewCount;

  const RatingStars({super.key, required this.rating, this.reviewCount = 0});

  @override
  Widget build(BuildContext context) {
    final value = rating;
    if (value == null) return const Text('Aucun avis');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < 5; index++)
          Icon(index < value ? Icons.star : Icons.star_border, color: Colors.amber, size: 16),
        const SizedBox(width: 4),
        Text('${value.toStringAsFixed(1)} ($reviewCount)'),
      ],
    );
  }
}

class ProductRating extends StatelessWidget {
  final Product product;
  const ProductRating({super.key, required this.product});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reviewStore,
    builder: (context, _) => RatingStars(
      rating: reviewStore.ratingFor(product),
      reviewCount: reviewStore.reviewCountFor(product),
    ),
  );
}

class ProductReviewsSection extends StatelessWidget {
  final Product product;
  const ProductReviewsSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reviewStore,
    builder: (context, _) {
      final reviews = reviewStore.reviewsFor(product);
      final colors = Theme.of(context).colorScheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Avis clients (${reviewStore.reviewCountFor(product)})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (reviews.isEmpty)
            Text('Pas encore d avis. Commandez cet article pour partager votre experience.', style: TextStyle(color: colors.onSurfaceVariant))
          else
            for (final review in reviews) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [RatingStars(rating: review.rating.toDouble()), const Spacer(), if (review.createdAt != null) Text('${review.createdAt!.day}/${review.createdAt!.month}/${review.createdAt!.year}', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12))]),
                      if (review.comment.isNotEmpty) ...[const SizedBox(height: 6), Text(review.comment)],
                    ],
                  ),
                ),
              ),
            ],
        ],
      );
    },
  );
}

import 'package:flutter/material.dart';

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

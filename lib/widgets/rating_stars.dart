import 'package:flutter/material.dart';

class RatingStars extends StatelessWidget {
  final double? rating;
  const RatingStars({super.key, required this.rating});
  @override
  Widget build(BuildContext context) {
    final r = rating;
    if (r == null) {
      return const Text('pas encore noté');
    }
    return Row(
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < r ? Icons.star : Icons.star_border,
            color: Colors.amber,
            size: 16,
          ),
        SizedBox(width: 4),
        Text(r.toStringAsFixed(1)),
      ],
    );
  }
}

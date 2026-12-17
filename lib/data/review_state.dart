import 'package:flutter/foundation.dart';

import '../models/product.dart';

class ReviewStore extends ChangeNotifier {
  final Map<int, Map<String, ProductReview>> _submitted = {};

  void add(int productId, ProductReview review) {
    final orderId = review.orderId;
    if (orderId == null || orderId.isEmpty) return;
    (_submitted[productId] ??= {})[orderId] = review;
    notifyListeners();
  }

  List<ProductReview> reviewsFor(Product product) {
    final reviews = <String, ProductReview>{};
    for (var index = 0; index < product.reviews.length; index++) {
      final review = product.reviews[index];
      reviews[review.orderId ?? 'server-$index'] = review;
    }
    reviews.addAll(_submitted[product.id] ?? const {});
    return reviews.values.toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
  }

  int reviewCountFor(Product product) {
    final knownIds = product.reviews.map((review) => review.orderId).whereType<String>().toSet();
    final local = _submitted[product.id] ?? const <String, ProductReview>{};
    final additional = local.keys.where((id) => !knownIds.contains(id)).length;
    return product.reviewCount + additional;
  }

  double? ratingFor(Product product) {
    final local = _submitted[product.id] ?? const <String, ProductReview>{};
    final knownIds = product.reviews.map((review) => review.orderId).whereType<String>().toSet();
    final additional = local.entries.where((entry) => !knownIds.contains(entry.key)).map((entry) => entry.value.rating).toList();
    final count = reviewCountFor(product);
    if (count == 0) return null;
    final existingTotal = (product.rating ?? 0) * product.reviewCount;
    return (existingTotal + additional.fold<int>(0, (sum, rating) => sum + rating)) / count;
  }
}

final reviewStore = ReviewStore();

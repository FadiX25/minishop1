import 'package:flutter_test/flutter_test.dart';

import 'package:minishop1/models/product.dart';

void main() {
  test('Product.fromJson parses numeric and string fields', () {
    final product = Product.fromJson({
      'id': '42',
      'name': 'Smartphone Test',
      'description': 'Description',
      'price_tnd': '899,500',
      'category': 'smartphones',
      'image_url': 'https://example.com/product.jpg',
      'sku': 'SKU-42',
      'brand': 'Nova',
      'availability': 'in stock',
      'rating': 4.5,
      'review_count': 2,
      'reviews': [
        {'rating': 5, 'comment': 'Excellent'},
        {'rating': 4, 'comment': 'Tres bien'},
      ],
    });

    expect(product.id, 42);
    expect(product.title, 'Smartphone Test');
    expect(product.price, 899.5);
    expect(product.category, 'smartphones');
    expect(product.thumbnail, 'https://example.com/product.jpg');
    expect(product.sku, 'SKU-42');
    expect(product.brand, 'Nova');
    expect(product.inStock, isTrue);
    expect(product.rating, 4.5);
    expect(product.reviewCount, 2);
    expect(product.reviews, hasLength(2));
  });

  test('Product.fromJson handles unavailable products', () {
    final product = Product.fromJson({
      'id': 7,
      'name': 'Lampe',
      'description': '',
      'price_tnd': 29,
      'category': 'home-decoration',
      'availability': 'out of stock',
    });

    expect(product.id, 7);
    expect(product.price, 29);
    expect(product.inStock, isFalse);
  });

  test('Product.fromJson handles decimal-form numeric IDs', () {
    final product = Product.fromJson({
      'id': '7.0',
      'name': 'Accessory',
      'description': '',
      'price_tnd': 25,
      'category': 'mobile accessories',
      'availability': 'available',
    });

    expect(product.id, 7);
    expect(product.category, 'mobile-accessories');
    expect(product.inStock, isTrue);
  });
}

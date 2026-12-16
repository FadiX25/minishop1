import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minishop1/data/products_api_client.dart';

void main() {
  test('fetchProducts parses the Apps Script product array', () async {
    final client = ProductsApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/exec');
        return http.Response(
          jsonEncode([
            {
              'id': '14',
              'name': 'Phone One',
              'description': 'A test product',
              'price_tnd': '1200.50',
              'category': 'smartphones',
              'image_url': 'https://example.com/phone.jpg',
              'sku': 'PH-14',
              'brand': 'Example',
              'availability': 'in stock',
              'source_url': 'https://example.com/source',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final products = await client.fetchProducts();

    expect(products, hasLength(1));
    expect(products.single.id, 14);
    expect(products.single.price, 1200.5);
    expect(products.single.thumbnail, 'https://example.com/phone.jpg');
    expect(products.single.inStock, isTrue);
  });

  test('fetchProducts reports non-success HTTP responses', () async {
    final client = ProductsApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: MockClient((_) async => http.Response('Forbidden', 403)),
    );

    expect(client.fetchProducts(), throwsA(isA<ProductsApiException>()));
  });

  test('fetchProducts rejects insecure HTTP endpoints', () async {
    final client = ProductsApiClient(endpoint: 'http://example.com/exec');

    expect(client.fetchProducts(), throwsA(isA<ProductsApiException>()));
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';

class ProductsApiException implements Exception {
  final String message;

  const ProductsApiException(this.message);

  @override
  String toString() => message;
}

class ProductsApiClient {
  final String endpoint;
  final http.Client httpClient;

  ProductsApiClient({required this.endpoint, http.Client? httpClient})
    : httpClient = httpClient ?? http.Client();

  Future<List<Product>> fetchProducts() async {
    if (endpoint.trim().isEmpty) {
      throw const ProductsApiException(
        'Configurez PRODUCTS_API_URL pour charger le catalogue.',
      );
    }

    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasAuthority || uri.scheme != 'https') {
      throw const ProductsApiException(
        'L’URL du catalogue doit être une URL HTTPS valide.',
      );
    }

    try {
      final response = await httpClient
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ProductsApiException(
          'Le catalogue n’a pas pu être chargé (${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      final rows = decoded is List
          ? decoded
          : decoded is Map<String, dynamic>
          ? decoded['products'] ?? decoded['data']
          : null;

      if (rows is! List) {
        throw const ProductsApiException(
          'La réponse du catalogue doit être une liste de produits.',
        );
      }

      return rows
          .whereType<Map>()
          .map(
            (row) => Product.fromJson(
              row.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList();
    } on FormatException {
      throw const ProductsApiException(
        'La réponse du catalogue n’est pas au format JSON valide.',
      );
    } on http.ClientException {
      throw const ProductsApiException(
        'Impossible de contacter le serveur du catalogue.',
      );
    } on TimeoutException {
      throw const ProductsApiException(
        'Le serveur du catalogue met trop de temps a repondre. Reessayez.',
      );
    }
  }
}

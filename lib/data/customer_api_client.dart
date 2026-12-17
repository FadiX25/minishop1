import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/cart_item.dart';
import '../models/customer_details.dart';
import '../models/order_status.dart';

class CustomerApiException implements Exception {
  final String message;

  const CustomerApiException(this.message);

  @override
  String toString() => message;
}

class CustomerApiClient {
  final String endpoint;
  final http.Client httpClient;
  final bool _ownsClient;

  CustomerApiClient({required this.endpoint, http.Client? httpClient})
    : httpClient = httpClient ?? http.Client(),
      _ownsClient = httpClient == null;

  Future<String> saveOrder({
    required CustomerDetails customer,
    required List<CartItem> items,
  }) async {
    if (endpoint.trim().isEmpty) {
      throw const CustomerApiException(
        'Configurez CUSTOMER_API_URL pour enregistrer vos informations.',
      );
    }

    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasAuthority || uri.scheme != 'https') {
      throw const CustomerApiException(
        'L’URL client doit être une URL HTTPS valide.',
      );
    }

    try {
      var response = await httpClient
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: customer.toFormFields(items: items),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 302) {
        final location = response.headers['location'];
        final locationUri = location == null ? null : Uri.tryParse(location);
        if (locationUri == null) {
          throw const CustomerApiException(
            'L’envoi a peut-être été accepté, mais la confirmation est introuvable. Vérifiez Order Table avant de réessayer.',
          );
        }

        final redirectUri = uri.resolveUri(locationUri);
        if (redirectUri.scheme != 'https' ||
            redirectUri.host != 'script.googleusercontent.com') {
          throw const CustomerApiException(
            'Le serveur a renvoyé une redirection non reconnue. Vérifiez Order Table avant de réessayer.',
          );
        }
        response = await httpClient
            .get(redirectUri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 25));
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CustomerApiException(
          'Impossible de confirmer l’enregistrement (${response.statusCode}). Vérifiez Order Table avant de réessayer.',
        );
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        final responseText = response.body.toLowerCase();
        if (responseText.contains('dopost') &&
            (responseText.contains('not found') ||
                responseText.contains('تعذر العثور'))) {
          throw const CustomerApiException(
            'La version Apps Script déployée ne contient pas doPost. Modifiez le déploiement existant avec une nouvelle version.',
          );
        }
        throw const CustomerApiException(
          'Le serveur de commande a renvoyé une réponse invalide. Vérifiez que la dernière version Apps Script, avec doPost, est déployée comme application Web accessible à tous.',
        );
      }
      if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
        final message = decoded is Map<String, dynamic>
            ? decoded['error']?.toString()
            : null;
        final normalizedMessage = message?.toLowerCase() ?? '';
        if (normalizedMessage.contains('action de commande inconnue') ||
            normalizedMessage.contains('unknown order action')) {
          throw const CustomerApiException(
            'Le serveur Apps Script utilise un code different. Redepployez le code de ce projet sur le meme deploiement, ou configurez PRODUCTS_API_URL et CUSTOMER_API_URL avec la nouvelle URL /exec.',
          );
        }
        throw CustomerApiException(
          message ?? 'Le serveur n’a pas confirmé l’enregistrement.',
        );
      }
      final orderId = decoded['order_id']?.toString();
      if (orderId == null || orderId.isEmpty) {
        throw const CustomerApiException(
          'Order response did not include an order number. Check Order Table before retrying.',
        );
      }
      return orderId;
    } on http.ClientException {
      throw const CustomerApiException(
        'Impossible de contacter le serveur de commande.',
      );
    } on TimeoutException {
      throw const CustomerApiException(
        'Order confirmation timed out. Check Order Table before retrying to avoid a duplicate order.',
      );
    }
  }

  Future<List<OrderStatus>> lookupOrders({required String contact}) async {
    final uri = Uri.tryParse(endpoint);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) {
      throw const CustomerApiException('Configurez une URL HTTPS valide.');
    }
    try {
      var response = await httpClient
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
              'action': 'get_order_status',
              'contact': contact.trim(),
            },
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 302) {
        final location = response.headers['location'];
        final redirect = location == null ? null : uri.resolve(location);
        if (redirect == null ||
            redirect.scheme != 'https' ||
            redirect.host != 'script.googleusercontent.com') {
          throw const CustomerApiException('La confirmation de commande est introuvable.');
        }
        response = await httpClient
            .get(redirect, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 25));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CustomerApiException('Impossible de consulter la commande (${response.statusCode}).');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
        throw CustomerApiException(
          decoded is Map<String, dynamic>
              ? decoded['error']?.toString() ?? 'Aucune commande trouvée.'
              : 'Réponse invalide du serveur de commande.',
        );
      }
      final rawOrders = decoded['orders'];
      if (rawOrders is! List) {
        throw const CustomerApiException('Réponse invalide du serveur de commande.');
      }
      return rawOrders
          .whereType<Map>()
          .map((order) => OrderStatus.fromJson(
                order.map((key, value) => MapEntry(key.toString(), value)),
              ))
          .toList();
    } on http.ClientException {
      throw const CustomerApiException('Impossible de contacter le serveur de commande.');
    } on TimeoutException {
      throw const CustomerApiException('Le serveur met trop de temps à répondre. Réessayez.');
    } on FormatException {
      throw const CustomerApiException('La réponse du serveur de commande est invalide.');
    }
  }

  Future<void> saveReview({
    required String orderId,
    required int productId,
    required String email,
    required int rating,
    required String comment,
  }) async {
    final uri = Uri.tryParse(endpoint);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) {
      throw const CustomerApiException('Configurez une URL HTTPS valide.');
    }
    try {
      var response = await httpClient.post(
        uri,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'action': 'create_review',
          'order_id': orderId,
          'product_id': productId.toString(),
          'email': email,
          'rating': rating.toString(),
          'comment': comment.trim(),
        },
      ).timeout(const Duration(seconds: 25));
      if (response.statusCode == 302) {
        final location = response.headers['location'];
        final redirect = location == null ? null : uri.resolve(location);
        if (redirect == null ||
            redirect.scheme != 'https' ||
            redirect.host != 'script.googleusercontent.com') {
          throw const CustomerApiException('La confirmation de l avis est introuvable.');
        }
        response = await httpClient.get(redirect).timeout(const Duration(seconds: 25));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CustomerApiException('Impossible d enregistrer l avis (${response.statusCode}).');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
        final serverError = decoded is Map<String, dynamic>
            ? decoded['error']?.toString() ?? ''
            : '';
        if (serverError.toLowerCase().contains('missing order fields')) {
          throw const CustomerApiException(
            'Le serveur utilise une ancienne version. Redepployez le fichier google_apps_script/Code.gs pour activer les avis clients.',
          );
        }
        throw CustomerApiException(
          decoded is Map<String, dynamic>
              ? serverError.isNotEmpty ? serverError : 'Impossible d enregistrer l avis.'
              : 'Reponse invalide du serveur d avis.',
        );
      }
    } on http.ClientException {
      throw const CustomerApiException('Impossible de contacter le serveur d avis.');
    } on TimeoutException {
      throw const CustomerApiException('Le serveur d avis met trop de temps a repondre.');
    } on FormatException {
      throw const CustomerApiException('La reponse du serveur d avis est invalide.');
    }
  }

  void close() {
    if (_ownsClient) httpClient.close();
  }
}

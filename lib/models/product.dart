class Product {
  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double? rating;
  final int stock;
  final String? thumbnail;
  final String? sku;
  final String? brand;
  final String? availability;
  final String? sourceUrl;

  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    this.rating,
    this.stock = 0,
    this.thumbnail,
    this.sku,
    this.brand,
    this.availability,
    this.sourceUrl,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final id = _parseInt(json['id']);
    final title = _parseText(json['name'], fallback: 'Produit');
    final description = _parseText(json['description']);
    final category = _normalizeCategory(_parseText(json['category']));
    final price = _parseDouble(json['price_tnd']);
    final availability = _parseText(json['availability']);

    return Product(
      id: id,
      title: title,
      description: description,
      category: category,
      price: price,
      stock: _availabilityToStock(availability),
      thumbnail: _parseNullableText(json['image_url']),
      sku: _parseNullableText(json['sku']),
      brand: _parseNullableText(json['brand']),
      availability: availability.isEmpty ? null : availability,
      sourceUrl: _parseNullableText(json['source_url']),
    );
  }

  bool get inStock =>
      availability == null ? stock > 0 : !_isUnavailable(availability!);
  String get formattedPrice => '${price.toStringAsFixed(2)} TND';

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final normalized = value.trim();
      return int.tryParse(normalized) ??
          double.tryParse(normalized.replaceAll(',', '.'))?.toInt() ??
          0;
    }
    return 0;
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim().replaceAll(',', '.')) ?? 0;
    }
    return 0;
  }

  static String _parseText(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  static String? _parseNullableText(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static String _normalizeCategory(String category) {
    final normalized = category.toLowerCase().trim();
    if (normalized.contains('smartphone') || normalized.contains('phone')) {
      return 'smartphones';
    }
    if (normalized.contains('laptop') ||
        normalized.contains('ordinateur') ||
        normalized.contains('computer')) {
      return 'laptops';
    }
    if (normalized.contains('accessor')) {
      return 'mobile-accessories';
    }
    return normalized;
  }

  static int _availabilityToStock(String availability) {
    if (availability.isEmpty) return 1;
    final normalized = availability.trim().toLowerCase();
    if (_isUnavailable(normalized)) return 0;
    if (normalized == '0' || normalized == 'false' || normalized == 'no') {
      return 0;
    }
    return 1;
  }

  static bool _isUnavailable(String availability) {
    final normalized = availability.trim().toLowerCase();
    return normalized == 'unavailable' ||
        normalized == 'not available' ||
        normalized == 'out of stock' ||
        normalized == 'sold out' ||
        normalized == 'rupture' ||
        normalized == 'rupture de stock' ||
        normalized == '0' ||
        normalized == 'false' ||
        normalized == 'no';
  }
}

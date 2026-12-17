import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

class FavoritesStore extends ChangeNotifier {
  static const _key = 'favorite_product_ids';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  final Set<int> _productIds = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  int get count => _productIds.length;
  bool contains(int productId) => _productIds.contains(productId);

  Future<void> load() async {
    final ids = await _preferences.getStringList(_key) ?? const <String>[];
    _productIds
      ..clear()
      ..addAll(ids.map(int.tryParse).whereType<int>());
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle(int productId) async {
    if (productId <= 0) return;
    if (!_productIds.add(productId)) _productIds.remove(productId);
    notifyListeners();
    await _preferences.setStringList(
      _key,
      _productIds.map((id) => id.toString()).toList(),
    );
  }
}

class CartStore extends ChangeNotifier {
  static const _key = 'cart_quantities';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  final Map<int, int> _quantities = {};

  int get itemCount => _quantities.values.fold(0, (sum, count) => sum + count);
  int quantityFor(int productId) => _quantities[productId] ?? 0;
  bool get isEmpty => _quantities.isEmpty;

  Future<void> load() async {
    final encoded = await _preferences.getString(_key);
    if (encoded != null) {
      try {
        final values = jsonDecode(encoded);
        if (values is Map<String, dynamic>) {
          _quantities
            ..clear()
            ..addEntries(
              values.entries
                  .map((entry) {
                    final id = int.tryParse(entry.key);
                    final quantity = entry.value is num
                        ? (entry.value as num).toInt().clamp(1, 99).toInt()
                        : 0;
                    return MapEntry(id ?? 0, quantity);
                  })
                  .where((entry) => entry.key > 0 && entry.value > 0),
            );
        }
      } on FormatException {
        _quantities.clear();
      }
    }
    notifyListeners();
  }

  Future<void> add(Product product, {int quantity = 1}) async {
    if (product.id <= 0 || quantity <= 0) return;
    _quantities.update(
      product.id,
      (current) => (current + quantity).clamp(1, 99).toInt(),
      ifAbsent: () => quantity.clamp(1, 99).toInt(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> setQuantity(int productId, int quantity) async {
    if (quantity <= 0) {
      _quantities.remove(productId);
    } else {
      _quantities[productId] = quantity.clamp(1, 99).toInt();
    }
    notifyListeners();
    await _persist();
  }

  List<CartItem> itemsFor(List<Product> catalog) {
    final productsById = {for (final product in catalog) product.id: product};
    return [
      for (final entry in _quantities.entries)
        if (productsById[entry.key] case final product?)
          CartItem(product: product, quantity: entry.value),
    ];
  }

  Future<void> clear() async {
    _quantities.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() => _preferences.setString(
    _key,
    jsonEncode(
      _quantities.map((id, quantity) => MapEntry(id.toString(), quantity)),
    ),
  );
}

final favoritesStore = FavoritesStore();
final cartStore = CartStore();

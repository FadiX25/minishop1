import 'dart:developer' as developer;

import 'package:minishop1/data/products_data.dart';
import 'package:minishop1/utils/catalog_utils.dart';

void main() {
  developer.log('Nombre de produits : ${products.length}');
  developer.log('Prix moyen : ${averagePrice(products).toStringAsFixed(2)} DT');

  final cheap = cheapest(products);
  developer.log('Le moins cher : ${cheap?.title ?? 'aucun produit'}');
  developer.log('Catégories : ${categories(products).join(', ')}');

  for (final p in products) {
    developer.log('${p.title} : ${p.rating ?? 'pas encore noté'}');
  }
}

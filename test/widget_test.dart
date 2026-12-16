import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:minishop1/config/app_config.dart';
import 'package:minishop1/models/product.dart';
import 'package:minishop1/data/products_repository.dart';
import 'package:minishop1/screens/home_screen.dart';

class FakeProductsRepository implements ProductsRepository {
  final List<Product> products;

  FakeProductsRepository(this.products);

  @override
  Future<List<Product>> fetchProducts() async => products;
}

void main() {
  testWidgets('Home screen labels its local demo catalog', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Smartphone Nova X'), findsOneWidget);
    expect(
      find.text(
        'Catalogue de démonstration. Configurez PRODUCTS_API_URL pour charger les produits Google Sheets.',
      ),
      findsOneWidget,
    );
  }, skip: AppConfig.hasProductsApiUrl);

  testWidgets('Home screen shows catalog and filters products', (
    WidgetTester tester,
  ) async {
    final repository = FakeProductsRepository(const [
      Product(
        id: 1,
        title: 'Smartphone Nova X',
        description: 'Test',
        category: 'smartphones',
        price: 899,
        stock: 12,
      ),
      Product(
        id: 2,
        title: 'Ordinateur portable Air 14',
        description: 'Test',
        category: 'laptops',
        price: 1299,
        stock: 5,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('MiniShop'), findsOneWidget);
    expect(find.text('Smartphone Nova X'), findsOneWidget);

    await tester.tap(find.text('Téléphones'));
    await tester.pumpAndSettle();

    expect(find.text('Smartphone Nova X'), findsOneWidget);
    expect(find.text('Ordinateur portable Air 14'), findsNothing);
  });
}

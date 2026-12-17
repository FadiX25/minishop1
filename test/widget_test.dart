import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:minishop1/config/app_config.dart';
import 'package:minishop1/data/customer_api_client.dart';
import 'package:minishop1/models/customer_details.dart';
import 'package:minishop1/data/products_repository.dart';
import 'package:minishop1/models/cart_item.dart';
import 'package:minishop1/models/product.dart';
import 'package:minishop1/screens/customer_details_screen.dart';
import 'package:minishop1/screens/home_screen.dart';

class FakeProductsRepository implements ProductsRepository {
  final List<Product> products;

  FakeProductsRepository(this.products);

  @override
  Future<List<Product>> fetchProducts() async => products;
}

CartItem sampleCartItem() => const CartItem(
  product: Product(
    id: 1,
    title: 'Test product',
    description: '',
    category: 'test',
    price: 10,
    stock: 1,
  ),
  quantity: 2,
);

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

    expect(find.text('TeckNo'), findsOneWidget);
    expect(find.text('Smartphone Nova X'), findsOneWidget);

    await tester.tap(find.text('Téléphones'));
    await tester.pumpAndSettle();

    expect(find.text('Smartphone Nova X'), findsOneWidget);
    expect(find.text('Ordinateur portable Air 14'), findsNothing);
  });

  testWidgets('Customer form requires all customer details', (
    WidgetTester tester,
  ) async {
    final product = Product(
      id: 1,
      title: 'Test product',
      description: '',
      category: 'test',
      price: 10,
      stock: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerDetailsScreen(
          items: [CartItem(product: product, quantity: 1)],
        ),
      ),
    );

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Envoyer mes informations'));
    await tester.pumpAndSettle();

    expect(find.text('Ce champ est obligatoire.'), findsNWidgets(5));
  });

  test('Customer API follows the Apps Script response redirect once', () async {
    Map<String, String>? submittedFields;
    var postCount = 0;
    var getCount = 0;
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        postCount++;
        submittedFields = request.bodyFields;
        return http.Response(
          '',
          302,
          headers: {
            'location': 'https://script.googleusercontent.com/macros/echo?response=test',
          },
        );
      }

      getCount++;
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({'success': true, 'order_id': 'order-123'}),
        200,
      );
    });
    final api = CustomerApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: client,
    );

    await api.saveOrder(
      customer: const CustomerDetails(
        email: 'alex@example.com',
        firstName: 'Alex',
        lastName: 'Smith',
        phoneNumber: '+21612345678',
        deliveryAddress: '1 Main Street',
      ),
      items: [sampleCartItem()],
    );

    expect(submittedFields, {
      'email': 'alex@example.com',
      'first_name': 'Alex',
      'last_name': 'Smith',
      'phone_number': '+21612345678',
      'delivery_address': '1 Main Street',
      'request_id': '',
      'payment_method': 'cash_on_delivery',
      'items': '[{"product_id":1,"quantity":2,"unit_price_tnd":10.0}]',
    });
    expect(postCount, 1);
    expect(getCount, 1);
    client.close();
  });

  test('Customer API rejects redirects outside Google Apps Script', () async {
    var requestCount = 0;
    final client = MockClient((_) async {
      requestCount++;
      return http.Response(
        '',
        302,
        headers: {'location': 'https://example.org/response'},
      );
    });
    final api = CustomerApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: client,
    );

    await expectLater(
      api.saveOrder(
        customer: const CustomerDetails(
          email: 'alex@example.com',
          firstName: 'Alex',
          lastName: 'Smith',
          phoneNumber: '+21612345678',
          deliveryAddress: '1 Main Street',
        ),
        items: [sampleCartItem()],
      ),
      throwsA(
        isA<CustomerApiException>().having(
          (error) => error.message,
          'message',
          contains('redirection non reconnue'),
        ),
      ),
    );
    expect(requestCount, 1);
    client.close();
  });

  test('Customer API identifies a deployment missing doPost', () async {
    final client = MockClient(
      (_) async =>
          http.Response('<html>Script function not found: doPost</html>', 200),
    );
    final api = CustomerApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: client,
    );

    await expectLater(
      api.saveOrder(
        customer: const CustomerDetails(
          email: 'alex@example.com',
          firstName: 'Alex',
          lastName: 'Smith',
          phoneNumber: '+21612345678',
          deliveryAddress: '1 Main Street',
        ),
        items: [sampleCartItem()],
      ),
      throwsA(
        isA<CustomerApiException>().having(
          (error) => error.message,
          'message',
          contains('déployée ne contient pas doPost'),
        ),
      ),
    );
    client.close();
  });

  test('Customer API explains unrecognized non-JSON responses', () async {
    final client = MockClient(
      (_) async => http.Response('<html>deployment error</html>', 200),
    );
    final api = CustomerApiClient(
      endpoint: 'https://example.com/exec',
      httpClient: client,
    );

    await expectLater(
      api.saveOrder(
        customer: const CustomerDetails(
          email: 'alex@example.com',
          firstName: 'Alex',
          lastName: 'Smith',
          phoneNumber: '+21612345678',
          deliveryAddress: '1 Main Street',
        ),
        items: [sampleCartItem()],
      ),
      throwsA(
        isA<CustomerApiException>().having(
          (error) => error.message,
          'message',
          contains('réponse invalide'),
        ),
      ),
    );
    client.close();
  });
}

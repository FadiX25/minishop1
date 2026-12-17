import 'package:flutter_test/flutter_test.dart';
import 'package:minishop1/models/cart_item.dart';
import 'package:minishop1/models/cart_pricing.dart';
import 'package:minishop1/models/product.dart';

Product product(int id, double price) => Product(
  id: id,
  title: 'Article $id',
  description: '',
  category: 'test',
  price: price,
  stock: 10,
);

void main() {
  test('one unit pays delivery with no discount', () {
    final pricing = CartPricing.calculate([
      CartItem(product: product(1, 100), quantity: 1),
    ]);
    expect(pricing.subtotal, 100);
    expect(pricing.discount, 0);
    expect(pricing.deliveryFee, 7);
    expect(pricing.total, 107);
  });

  test('two units receive 20 percent off the lower-priced second unit', () {
    final pricing = CartPricing.calculate([
      CartItem(product: product(1, 100), quantity: 1),
      CartItem(product: product(2, 50), quantity: 1),
    ]);
    expect(pricing.discount, 10);
    expect(pricing.deliveryFee, 7);
    expect(pricing.total, 147);
  });

  test('three units receive 20 percent off subtotal and free delivery', () {
    final pricing = CartPricing.calculate([
      CartItem(product: product(1, 100), quantity: 2),
      CartItem(product: product(2, 50), quantity: 1),
    ]);
    expect(pricing.subtotal, 250);
    expect(pricing.discount, 50);
    expect(pricing.deliveryFee, 0);
    expect(pricing.total, 200);
  });
}

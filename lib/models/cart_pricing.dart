import 'cart_item.dart';

class CartPricing {
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double total;
  final int unitCount;

  const CartPricing({
    required this.subtotal,
    required this.discount,
    required this.deliveryFee,
    required this.total,
    required this.unitCount,
  });

  factory CartPricing.calculate(List<CartItem> items) {
    final subtotal = _money(items.fold<double>(
      0,
      (sum, item) => sum + item.product.price * item.quantity,
    ));
    final unitCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
    var discount = 0.0;
    if (unitCount >= 3) {
      discount = _money(subtotal * 0.20);
    } else if (unitCount == 2) {
      final unitPrices = <double>[];
      for (final item in items) {
        for (var i = 0; i < item.quantity; i++) {
          unitPrices.add(item.product.price);
        }
      }
      unitPrices.sort();
      discount = _money(unitPrices[1] * 0.20);
    }
    final deliveryFee = unitCount == 0 || unitCount >= 3 ? 0.0 : 7.0;
    return CartPricing(
      subtotal: subtotal,
      discount: discount,
      deliveryFee: deliveryFee,
      total: _money(subtotal - discount + deliveryFee),
      unitCount: unitCount,
    );
  }

  static double _money(double value) => (value * 100).round() / 100;
}

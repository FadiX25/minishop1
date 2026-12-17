import 'dart:convert';

import 'cart_item.dart';

class CustomerDetails {
  final String email;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String deliveryAddress;

  const CustomerDetails({
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.deliveryAddress,
  });

  Map<String, String> toFormFields({required List<CartItem> items}) => {
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'phone_number': phoneNumber,
    'delivery_address': deliveryAddress,
    'items': jsonEncode(
      items
          .map(
            (item) => {
              'product_id': item.product.id,
              'quantity': item.quantity,
              'unit_price_tnd': item.product.price,
            },
          )
          .toList(),
    ),
  };
}

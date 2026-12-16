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

  Map<String, String> toFormFields() => {
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'phone_number': phoneNumber,
    'delivery_address': deliveryAddress,
  };
}

class AppConfig {
  static const productsApiUrl = String.fromEnvironment(
    'PRODUCTS_API_URL',
    defaultValue: 'https://script.google.com/macros/s/AKfycbwOtDbP-N3gImpmebnG5YrBYEo7jvS7m0ajQqx99C-USInVjh0w_ONzJwqn-CQS4m8m/exec',
  );
  static const customerApiUrl = String.fromEnvironment(
    'CUSTOMER_API_URL',
    defaultValue: productsApiUrl,
  );

  static bool get hasProductsApiUrl => productsApiUrl.trim().isNotEmpty;
}

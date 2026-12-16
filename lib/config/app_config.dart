class AppConfig {
  static const productsApiUrl = String.fromEnvironment(
    'PRODUCTS_API_URL',
    defaultValue: 'https://script.google.com/macros/s/AKfycbwO9tloHEc9UZNMBJl88-aH3sgiRjjjKDGtPwzsAdCB9QoiUSP-IQO06LNmiYQPe4bq/exec',
  );
  static const customerApiUrl = String.fromEnvironment(
    'CUSTOMER_API_URL',
    defaultValue: productsApiUrl,
  );

  static bool get hasProductsApiUrl => productsApiUrl.trim().isNotEmpty;
  static bool get hasCustomerApiUrl => customerApiUrl.trim().isNotEmpty;
}

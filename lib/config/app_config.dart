class AppConfig {
  static const productsApiUrl = String.fromEnvironment(
    'PRODUCTS_API_URL',
    defaultValue: '',
  );

  static bool get hasProductsApiUrl => productsApiUrl.trim().isNotEmpty;
}

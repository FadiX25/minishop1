class AppConfig {
  static const productsApiUrl = String.fromEnvironment(
    'PRODUCTS_API_URL',
    defaultValue: 'https://script.google.com/macros/s/AKfycbwOtDbP-N3gImpmebnG5YrBYEo7jvS7m0ajQqx99C-USInVjh0w_ONzJwqn-CQS4m8m/exec',
  );
  static const customerApiUrl = String.fromEnvironment(
    'CUSTOMER_API_URL',
    defaultValue: productsApiUrl,
  );
  static const stockAgentWebhookUrl = String.fromEnvironment(
    'STOCK_AGENT_WEBHOOK_URL',
    defaultValue: 'https://nour25.app.n8n.cloud/webhook/stock-agent',
  );
  static const stockAgentApiKey = String.fromEnvironment('STOCK_AGENT_API_KEY');

  static bool get hasProductsApiUrl => productsApiUrl.trim().isNotEmpty;
  static bool get hasStockAgentConfig =>
      stockAgentWebhookUrl.trim().isNotEmpty &&
      stockAgentApiKey.trim().isNotEmpty;
}
